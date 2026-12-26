module Hokusai
  module Automation
    class Client
      # Public: Represents a located Hokusai::Block
      class Block
        attr_reader :uuid, :client

        def self.locate(selector, client)
          value = client.make_request("locate", { selector: selector }).first

          if value.nil?
            raise Hokusai::Automation::Error.new("No match found for #{selector}")
          end

          new(value, client)
        end

        def self.locate_all(selector, client)
          value = client.make_request("locate", { selector: selector })

          value.map do |val|
            new(val, client)
          end
        end

        # Public: Initializer
        #
        # uuid - the unique id of the located Hokusai::Node
        # client - the calling Hokusai::Automation::Client
        #
        def initialize(uuid, client)
          @uuid = uuid
          @client = client
        end

        [[:left, 0], [:middle, 1], [:right, 2]].each do |(type, button)|
          define_method("#{type}_click") do
            client.make_request("click", {uuid: uuid, button: button})
          end

          define_method("#{type}_mousedown") do
            client.make_request("mousedown", {uuid: uuid, button: button})
          end

          define_method("#{type}_mouseup") do
            client.make_request("mouseup", {uuid: uuid, button: button})
          end
        end
    
        # Public: Sends a left click command to this block
        #
        # Returns nothing
        def click
          left_click
        end

        def mousedown
          left_mousedown
        end

        # Public: Sends a left mouseup command to this block
        #
        # Returns nothing
        def mouseup
          left_mouseup
        end

        # Public: Fetches a prop for this block by name
        #
        # name - the name of the prop
        #
        # Returns the prop value, if one exists
        def prop(name)
          client.make_request("attribute", { uuid: uuid, attribute_name: name})
        end

        # Public: Invokes a method on this block
        #
        # name - the method to invoke
        #
        # Returns the return value of the method
        def invoke(name, *args)
          client.make_request("invoke", {uuid: uuid, method: name, args: args})
        end

        # Public: Hover over this block
        #
        # Returns nothing
        def hover
          client.make_request("hover", { uuid: uuid })
        end

        # Public: Drag this block to a new place
        #
        # x - target x coordinate (float)
        # y - target y coordinate (float)
        #
        # Returns nothing
        def drag_to(x, y)
          client.make_request("drag", {uuid: uuid, x: x, y: y})
        end

        # Public: Sends a string or array of keys to this block
        #
        # keys - String | Array(Symbol | String)
        #
        # Returns nothing
        def send_keys(keys)
          case keys
          when String
            encoded = KeysTranscoder.encode(keys.chars)
          else
            encoded = KeysTranscoder.encode(keys)
          end

          client.make_request("keyboard", {uuid: uuid, keys: encoded})
        end
    
        # Public: Scrolls to y coordinate
        #
        # to - a y coordinate
        #
        # Returns nothing
        def scroll(to)
          client.make_request("mousewheel", { uuid: uuid, scroll_amount: to })
        end
      end
    end
  end
end
