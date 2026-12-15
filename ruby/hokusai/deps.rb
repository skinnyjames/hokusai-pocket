require_relative "./deps/manifest"

module Hokusai
  module Deps
    # Internal: A namespace that dependencies are loaded into
    module Sandbox; end

    # Internal: A proxy class to refer to dependencies
    #
    # Examples
    #
    #   # dependency classes/constants are unrolled directly
    #   Hokusai.deps.Sumi.Checkbox
    #   # use + to unroll dependency modules
    #   include +Hokusai.deps.Sumi.Animated
    #
    class Proxy
      def initialize(mod)
        @mod = mod
      end

      def method_missing(method, *args, **kwargs, &block)
        if method =~ /^[A-Z]+[a-z0-9\_]*/ && @mod.const_defined?(method)
          obj = @mod.const_get(method)
          if obj.is_a?(Class) || !obj.is_a?(Module)
            return obj
          else
            return Proxy.new(obj)
          end
        else
          if method.to_s == "+@"
            @mod
          else
            @mod.send(method, *args, **kwargs, &block)
          end
        end
      end
    end

    # Internal: Processes installed manifests, auto-registers exported assets, and loads dependencies into Hokusai::Deps::Sandbox
    class Loader
      def self.from(path = "Pocketfile")
        manifest = Manifest.new(path)
        manifest.parse

        new(manifest)
      end

      def asset_path(*args)
        File.join("compositions", *args)
      end

      def initialize(manifest)
        @manifest = manifest
        manifest.load!.each do |dep|
          entry = dep.exports.entrypoint
          code = RubyResolver.new(File.join(dep.root, entry)).code
          Sandbox.module_eval(code)

          Hokusai::Backend.on_dependency_assets do
            dep.exports.load_assets
            ns = dep.exports.namespace

            dep.exports.images.each do |name, path|
              Hokusai.images.register "#{ns}/#{name}", Hokusai::Image.from_file(File.join(dep.root, path.to_s))
            end

            dep.exports.musics.each do |name, path|
              Hokusai.musics.register "#{ns}/#{name}", Hokusai::Music.from_file(File.join(dep.root, path.to_s))
            end

            dep.exports.fonts.each do |name, data|
              Hokusai.fonts.register "#{ns}/#{name}", Hokusai::Font.from_ext(File.join(dep.root, data[:path].to_s), data[:size].to_i, data[:codepoints])
              if data[:activate]
                Hokusai.fonts.activate "#{ns}/#{name}"
              end
            end
          end
        end
      end
    end
  end
end