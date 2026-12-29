require_relative "./node_mounter"
require_relative "./meta"

module Hokusai
  class NodeProxy
    def initialize
      @events = {}
    end

    def on(type, &block)
      @events[type] = block
    end
  end

  # Internal: Container for the AST, props, events, and children
  #           available on [Hokusai::Block#node](/api/Hokusai/Block#node)
  # 
  class Node
    attr_reader :ast, :node, :uuid, :meta, :portal

    def self.build(klass, parent = nil, &block)
      ast = NodeBuilder.build(klass, &block)

      new(ast, parent)
    end

    def self.parse(template, name = "root", parent = nil)
      ast = Ast.parse(template, name)

      new(ast, parent)
    end

    # Internal: Is this node a slot?
    # 
    # Returns boolean
    def slot?
      ast.slot?
    end

    # Internal: name of this node
    # 
    # Returns String
    def type
      ast.type
    end

    # Internal: Get a event by name (if one exists)
    # 
    # name - Name of the event
    # 
    # Returns [Hokusai::Ast::Event](/api/Hokusai/Ast/Event) or nil if none exists
    def event(name)
      ast.event(name)
    end

    def destroy; end

    RANDOM_LEN = 6

    def initialize(ast, portal = nil)
      @ast = ast
      @portal = portal
      @meta = Meta.new
      @uuid ||= begin
        value = Random.rand(36**RANDOM_LEN)
        id = value.to_s(36)
        id.ljust(RANDOM_LEN, '0')[0...RANDOM_LEN]
      end
    end

    def mount(klass, providers: {})
      NodeMounter.new(self, klass, previous_providers: providers).mount
    end

    # Internal: Emit event to subscribers
    def emit(name, **args)
      if node = portal
        if event = node.event(name)
          meta.publisher.notify(event.value.name, **args)
        else
          raise Hokusai::Error.new("Invocation failed: @#{name} doesn't exist on #{node.type}")
        end
      end
    end

    def add_evented_styles(klass, event_name)
      return if portal.nil?

      portal.ast.style_list.each do |style_name|
        style = klass.styles_get[style_name]
        
        if style.nil?
          raise ArgumentError.new("Style (#{style_name}) doesn't exist in the styles for this block #{klass} - #{klass.styles_get.keys}")
        end

        if sattr = style[event_name]
          sattr.each do |key, value|
            meta.set_prop(key.to_sym, value)
          end
        end
      end
    end

    def add_styles(klass)
      return if portal.nil?

      portal.ast.style_list.each do |style_name|
        style = klass.styles_get[style_name]

        raise Hokusai::Error.new("Style #{style_name} doesn't exist in the styles for this block #{klass} - #{klass.styles_get.keys}") if style.nil?

        if sattr = style["default"]
          sattr.each do |key, value|
            meta.set_prop(key.to_sym, value) unless value.nil?
          end
        end
      end
    end

    def add_props_from_block(parent, context: nil)
      if local_portal = portal
        if block = parent
          context&.proxies&.each { |proxy, value| proxy.value = value if proxy }

          local_portal.ast.props.each do |_, prop|
            method = prop.value.method

            case prop.computed?
            when true
              if prop.value.args.size > 0 && context
                value = context.send_target(block, prop.value)
              elsif context&.table&.[](method)
                value = context.table[method]
              else
                if method.is_a?(Proc)
                  if local_portal.ast.loop?
                    proxy = local_portal.ast.loop.proxy
                    proxy.value = context.table[local_portal.ast.loop.var]
                  end
                  value = block.instance_eval(&method)
                else
                  value = block.instance_eval(method)
                end
              end
            else
              value = method
            end

            meta.set_prop(prop.name.to_sym, value)
          end
        end
      end
    end
  end
end