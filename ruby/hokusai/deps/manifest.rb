module Hokusai
  # Public: Contains all logic in fetching, loading, and managing remote dependencies
  module Deps; end
end

require_relative "./sources"
require_relative "./registry"
require_relative "./orchestrator"
require_relative "./microtar"

module Hokusai
  module Deps
    # Internal: A class for evaluating a hokusai-pocket dependency manfiest
    class Manifest
      def self.const_missing(name)
        sandbox = Hokusai::Deps::Sandbox
        sandbox.const_defined?(name) ? sandbox.const_get(name) : name
      end
      
      attr_reader :path, :imports, :exports, :pending

      module DSL
        def imports
          @imports
        end

        def exports
          @exports
        end

        def import(&block)
          @imports = Imports.import(&block)
        end

        def export(namespace = nil, &block)
          @exports = Exports.export(namespace, &block)
        end

        class Imports
          attr_reader :dependencies

          def self.import(&block)
            obj = new

            obj.instance_eval(&block)

            obj
          end

          def initialize
            @dependencies = []
          end

          def remote(url: nil, github: nil, path: nil, sha: nil, tag: nil, branch: "main")
            if !github.nil? then source = Sources::GitHub.new(github, sha: sha, tag: tag, branch: branch)
            elsif !url.nil? then source = Sources::Remote.new(url)
            else
              raise Hokusai::Error.new("Unsupported source, not in { :url, :github}")
            end

            dependencies << source
          end
        end

        class Exports
          def self.export(namespace, &block)
            obj = new(namespace)
            
            obj.instance_eval(&block)

            raise Hokusai::Error.new("Manfiest has no entrypoint!") if obj.entrypoint.nil?

            obj
          end

          attr_reader :entrypoint, :namespace, :fonts, :images, :musics

          def initialize(namespace)
            @namespace = namespace.to_s
            @entrypoint = nil
            @fonts = {}
            @images = {}
            @musics = {}
          end

          def entrypoint(path = nil)
            return @entrypoint if path.nil?

            @entrypoint = path
          end

          def assets(&block)
            @assets = block
          end

          def load_assets
            instance_eval(&@assets) if @assets
          end

          def font(name, path, size: 36, codepoints: nil, activate: false)
            @fonts[name.to_s] = { path: path, size: size, codepoints: codepoints, activate: activate }
          end

          def image(name, path)
            @images[name.to_s] = path
          end

          def music(name, path)
            @musics[name.to_s] = path
          end
        end
      end

      DOWNLOAD_PATH = "compositions"
      LOCKFILE = "hokusai.lock"
      include DSL

      attr_reader :path, :from, :registry, :done, :lock, :parsed

      # Public: Initialize a manifest
      # 
      # path - the path to this module's manifest relative to the project root
      # from - the dependent source for this module
      def initialize(path = "Pocketfile", from: nil, registry: nil)
        @path = path
        @from = from
        @registry = registry || Hokusai::Deps::Registry.new
        @registry << self
        @done = resolved?
        @pending = 0
  
        if lock.nil? && File.exists?(LOCKFILE)
          @lock = JSON.parse(File.read(LOCKFILE))
        elsif lock.nil?
          @lock = {}
        else
          @lock = lock
        end
      end

      def dir_name
        from ? from.dir_name : "root"
      end

      def root
        File.join(DOWNLOAD_PATH, dir_name)
      end

      def load!
        parse

        dstack = []
        stack = dependencies

        while !stack.empty?
          man = stack.pop
          man.parse if man.resolved?
          dstack << man

          stack.concat man.dependencies
        end

        dstack.reverse.uniq(&:name)
      end

      def resolved?
        (!path.nil? && File.exist?(path))
      end

      def fetching?
        @fetching
      end

      def fetching!
        @fetching = true
      end

      def ready?
        done? && dependencies.all?(&:done?)
      end

      def done?
        @done
      end

      def done!
        @done = true
      end

      def name
        from&.name || "root"
      end

      def key
        from&.key || "root"
      end

      def parse
        file = File.read(path)
        instance_eval(file)
        @parsed = true
      end

      def dependencies
        if (imports&.dependencies&.size || 0) > 0
          @deps ||= imports&.dependencies&.map do |source|
            manifest_location = File.join(DOWNLOAD_PATH, source.dir_name, "Pocketfile")
            registry[source.key] || Manifest.new(manifest_location, from: source, registry: registry)
          end
        else
          []
        end
      end

      def execute
        parse if resolved?

        dependencies.each do |manifest|
          if manifest.resolved?
            manifest.done!
            next
          end

          next if manifest.fetching?
          
          manifest.fetching!
          fetch(manifest)
        end
      end

      def ensure_dir(*parts)
        agg = "."
        while part = parts.shift
          Dir.mkdir("#{agg}/#{part}") unless Dir.exists?("#{agg}/#{part}")

          agg = "#{agg}/#{part}"
        end
      end

      def fetch(manifest)
        manifest.from.fetch(manifest) do |res|
          res.follow! do |res|
            unless res.code == 200
              raise Hokusai::Error.new("Could not fetch manifest: #{name} #{res.inspect}")

              next
            end
            
            path = [DOWNLOAD_PATH, manifest.dir_name]

            ensure_dir(*path)
            ensure_dir(DOWNLOAD_PATH, ".cache", manifest.dir_name)
            io = File.open(File.join(DOWNLOAD_PATH, ".cache", manifest.dir_name, "download.tar.gz"), "w+")
            
            begin
              # we need to slurp the whole gzip
              # because mruby-libdeflate expects a string
              gzip = res.body.all
              decompressor = Deflate::Decompressor.new
              tar = decompressor.gzip(gzip)
              io << tar
              io.rewind

              reader = Microtar::Reader.new(io)
              reader.each_entry do |entry|
                # strip the generated path
                file_path = entry.name.split(File::SEPARATOR)
                file_path.shift

                if entry.full_name.start_with?(File::SEPARATOR) || file_path.include?("..")
                  raise Microtar::SecureRelativePathError.new(entry.full_name)
                end

                if entry.directory? then ensure_dir(*path, *file_path)
                elsif entry.file? 
                  rest = [*path, *(file_path[0...-1])]

                  ensure_dir(*rest)
                  File.open([*rest, file_path.last].join(File::SEPARATOR), "w") do |io|
                    while data = entry.read
                      io << data
                    end
                  end
                end
              end

              parse
            ensure
              @pending -= 1
              manifest.done!
              io.close
            end
          end
        end
      end
    end
  end
end