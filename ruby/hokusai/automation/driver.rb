require_relative "./driver_commands/base"
require_relative "./driver_commands/get_attribute"
require_relative "./driver_commands/invoke"
require_relative "./driver_commands/locate"
require_relative "./driver_commands/trigger_keyboard"
require_relative "./driver_commands/trigger_mouse"
require_relative "./driver_commands/trigger_tap"
require_relative "./driver_command_queue"

module Hokusai
  module Automation
    # Public: Driver used to automate Hokusai applications.  Run from the same process as the application
    #
    # Examples
    #
    #   transport = Hokusai::Automation::TCPServer.new("127.0.0.1", 4666)
    #   driver = Hokusai::Automation::Driver.new(transport)
    #   driver.serve
    #   #
    #   command = Hokusai::Automation::DriverCommands::Locate.new({ selector: "#container"})
    #   driver.execute(command)
    #   driver.complete
    #   driver.results[command.request_id] # => the command result
    #   driver.stop
    #
    class Driver
      attr_reader :server, :queue, :results

      # Public: Initializer
      #
      # transport - a compatible transport [Hokusai::Automation::Server](/api/Hokusai/Automation/Server)
      #
      def initialize(adapter)
        @queue = DriverCommandQueue.new
        @results = {}
        @server = adapter
      end

      # Public: sets a callback used for Fiber scheduling
      #
      # block - a callback
      #
      # Returns nothing
      def on_tick(&block)
        @on_tick = block
      end

      # Internal: Called from the backend after a frame render
      #
      # Returns nothing
      def tick
        complete
        
        server.poll
        @on_tick&.call
      end

      # Public: Starts the transport
      #
      # Returns nothing
      def serve
        @server.start(self)
      end

      # Public: Stops the transport
      #
      # Returns nothing
      def stop
        @server&.stop
      end

      # Public: Processes any completed commands and sets them to #results
      #
      # Returns nothing
      def complete
        queue.completed(results)
      end
      
      # Public: Adds a driver command to the queue to be executed
      #         Commands process one-by-one on each iteration of the UI loop.
      #         When a command is finished, its result will be populated in `#results`
      #
      # command - A [Hokusai::Automation::DriverCommands](/api/Hokusai/Automation/DriverCommands)
      #
      # Returns nothing
      def execute(command)
        queue.commands << command
      end

      # Internal: Process a command with the given UI state
      #           Results will added to the results hash and picked up by the current server request
      # 
      # blocks - a tuple containing a block and its parent
      # canvas - the current canvas being painted
      # input - the application input state for this loop iteration
      def process(blocks, canvas, input)
        queue.process(blocks, canvas, input)
      end
    end
  end
end
