module Hokusai::Automation
  # Internal: A queue of DriverCommands
  #           The queue is processed async on each iteration of the event loop
  class DriverCommandQueue
    attr_accessor :commands

    def initialize
      @commands = []
    end

    # Internal: Process any completed commands and add results to provided hashmap
    #
    # results - a hashmap to set results to
    #
    # Returns nothing
    def completed(results)
      if command = commands[0]
        # command was added in the middle of a render cycle, don't complete it.
        return if command.waiting?

        if value = command.on_complete
          case value
          when ::Hokusai::Automation::Error
            results[command.request_id] = [command, value]
          else
            results[command.request_id] = [command, value]
          end
        end

        if command.done?
          commands.shift
        end
      end
    end

    # Internal: Processes any availabe commands in the queue
    #
    # blocks - An array/tuple of [block, parent]
    # canvas - a Hokusai::Canvas
    # input - a Hokusai::Input
    #
    # Returns a Tuple containing the command and it's wrapped return value
    def process(blocks, canvas, input)
      return nil if commands.empty?

      command = commands[0]

      if @mouse_pos
        input.mouse.pos = @mouse_pos.dup
      end

      # wait for the start of the render loop
      # 
      # if there is no parent, execute the command
      return if !blocks[1].nil? && command.waiting?

      command.pending! if command.waiting?
      if mouse_pos = command.execute(blocks, canvas, input)
        Log.info { mouse_pos.inspect } if mouse_pos.is_a?(Hokusai::Vec2)
        @mouse_pos = mouse_pos if mouse_pos.is_a?(Hokusai::Vec2)
      end
    end
  end
end
