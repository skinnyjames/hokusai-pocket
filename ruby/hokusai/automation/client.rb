require_relative "./constants"
require_relative "./client/block"

module Hokusai
  module Automation
    # Public: A client used to automate Hokusai application
    class Client
      attr_reader :transport

      # Public: Initializer
      #
      # transport - a compatible transport
      #
      def initialize(transport)
        @transport = transport
        loop do
          break if make_request("ready", {})
        end
      end

      # Internal: Makes a request across the transport
      #
      # command - One of Hokusai::Automation::ROUTES.keys (String)
      # data - a hash of related command data
      # 
      # Returns the value from the command (anything)
      def make_request(command, data)
        transport.request(command, data)
      end

      # Public: Closes the transport
      #
      # Returns nothing
      def close
        transport.close
      end

      # Public: Locates a Hokusai::Block by it's node selector
      #
      # selector - a Node/Ast selector string
      # block - a callback that yields the located Client::Block
      # 
      # Returns Client::Block if no callback provided
      def block(selector)
        block = Client::Block.locate(selector, self)
        if block_given?
          yield block
        else
          block
        end
      end

      # Public: alias for block
      def blocks(selector)
        blocks = Client::Block.locate_all(selector, self)
        if block_given?
          yield blocks
        else
          blocks
        end
      end
    end
  end
end
