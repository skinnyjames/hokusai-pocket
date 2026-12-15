module Hokusai
  module Deps
    # Internal: Tracks manifests in a Graph
    class Registry
      attr_reader :manifests, :inverted

      def initialize(manifests = [])
        @manifests = manifests
        @inverted = false
      end

      def <<(manifest)
        manifests << manifest if self[manifest.key].nil?
      end

      def invert
        @inverted = true
        
        self
      end

      def dag
        graph = Barista::Graph.new
        
        manifests.dup.each do |manifest|
          graph.add(manifest.key)

          manifest.dependencies.each do |dependency|
            if inverted
              graph.add_edge(manifest.key, dependency.key)
            else
              graph.add_edge(dependency.key, manifest.key)
            end
          end
        end

        graph
      end

      def [](name)
        to_groups[name]
      end

      def reset
        @manifests = []
        @inverted = false

        self
      end

      # given `barista cli raylib:ok=true`
      # def filter(names, lock = {})
      #   lookup = to_groups
      #   results = []

      #   reduced = names.reduce do |first, second|
      #     if dag.upstreams(first).include?(second)
      #       first
      #     else dag.upstreams(second).include?(first)
      #       second
      #     end
      #   end

      #   results << lookup[reduced]

      #   stack = names.clone

      #   while name = stack.shift
      #     manifest = lookup[name]
      #     active = false
      #     intern = []

      #     manifest.dependencies.each do |dep|
      #       missing = dep.missing(lock.dig(manifest.key, dep.key) || {})
      #       isactive = dep.active(lock.dig(manifest.key, dep.key) || {})

      #       if missing || isactive && !lock.dig(manifest.key, dep.key).nil?
      #         active = true
      #       end

      #       if isactive
      #         intern << lookup[dep.key]
      #       end

      #       stack.unshift dep.key
      #     end

      #     if active
      #       results << manifest
      #     end

      #     results.concat(intern)
      #   end

      #   results.map(&:name).uniq
      # end

      def upstreams(manifest)
        lookup = to_groups
        filtered = dag.filter([manifest])
        (filtered - [manifest]).sort.map do |name|
          lookup[name]
        end
      end

      def dependents(manifest)
        lookup = to_groups
        manifests.reduce([]) do |memo, imanifest|
          if imanifest.dependencies.map(&:key).include?(manifest.key)
            memo << lookup[imanifest.key]
          end

          memo
        end
      end

      def to_groups
        manifests.reduce({}) do |memo, manifest|
          memo[manifest.key] = manifest
          memo
        end
      end
    end
  end
end