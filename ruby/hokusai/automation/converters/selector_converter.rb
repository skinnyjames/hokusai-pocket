require_relative "../selector"

class StringScanner
  def initialize(str)
    @match = nil
    @str = str
  end

  def scan(pattern)
    @match = @str.match(pattern)
    if @match
      @str = @str[(@match[0].length)...@str.length]
      @match[0]
    else
      nil
    end
  end

  def [](capture_group)
    @match[capture_group]
  end

  def terminate
    @terminated = true
  end

  def rest
    @str
  end

  def eos?
    @str.nil? || @str == '' || @terminated
  end
end

module Hokusai::Automation
  module Converters
    # Internal: parses a selector string into a Hokusai::Automation::Selector
    module SelectorConverter
      # Internal: Parse the selector string
      #
      # selector - string
      #
      # Returns Hokusai::Automation::Selector
      def self.parse_selectors(selector)
        final = []
        scanner = StringScanner.new(selector)

        while !scanner.eos?
          if node = scan_node(scanner)
            id = scan_id(scanner)
            classes = scan_classes(scanner)
            final << Selector.new(node, id, classes)
            scan_space(scanner)
          elsif id = scan_id(scanner)
            classes = scan_classes(scanner)
            final << Selector.new(nil, id, classes)

            scan_space(scanner)
          elsif classes = scan_classes(scanner)
            final << Selector.new(nil, nil, classes)

            scan_space(scanner)
          else
            scanner.terminate

            if scanner.rest&.empty?
              scanner.terminate
            else
              raise Automation::Error.new("Error Scanning: Improperly formatted selector: #{scanner.rest}")
            end
          end
        end

        final
      end

      private

      def self.scan_id(scanner)
        return if scanner.eos?
        if match = scanner.scan(/^\#[A-Za-z0-9-_]+/)
          match[1..-1]
        end
      end

      def self.scan_classes(scanner)
        return if scanner.eos?
        if match = scanner.scan(/^(\.[A-Za-z0-9-_]+)+/)
          match.split(".").reject!(&:empty?)
        end        
      end

      def self.scan_node(scanner)
        return if scanner.eos?
        scanner.scan(/^[A-Za-z0-9-_]+/)
      end

      def self.scan_space(scanner)
        return if scanner.eos?
        scanner.scan(/\s*/)
      end
    end
  end
end