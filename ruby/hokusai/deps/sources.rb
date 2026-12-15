module Hokusai
  module Deps
    module Sources
      # Internal: Base source class
      class Source
        def matches?(source)
          hash == source.hash
        end

        def name
          key
        end

        def dir_name
          key.gsub(/[^A-Za-z0-9._-]/, "_")
        end
      end

      # Internal: A remote source that resolves to a .tar.gz with a Hokusai export
      class Remote < Source
        attr_reader :url, :sha
      
        def initialize(url)
          @url = url
        end

        def fetch(receiver = self, &block)
          req = Hokusai::Request.init(receiver, url)
          req.execute("/", {method: "GET"}, &block)
        end

        def key
          [url].join("")
        end
      end

      # Internal: A GitHub source
      class GitHub < Source
        attr_reader :slug, :sha, :tag, :branch

        def initialize(slug, sha: nil, tag: nil, branch: "main")
          @slug = slug
          @sha = sha
          @tag = tag
          @branch = branch
        end

        def ref
          sha || tag || branch
        end

        def fetch(receiver = self, &block)
          req = Hokusai::Request.init(receiver, "https://github.com")
          req.execute("/#{slug}/tarball/#{ref}", {method: "GET"}, &block)
        end

        def key
          [slug, sha, tag, branch].join("-")
        end
      end
    end
  end
end
