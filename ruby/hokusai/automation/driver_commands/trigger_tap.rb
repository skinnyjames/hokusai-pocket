module Hokusai::Automation
  module DriverCommands
    class TriggerTap < Base 
      def execute(_blocks, _canvas, input)
        @input = input
        return if @step.nil?

        down = @step == :down
        input.touch.type = down ? :tap : :none
        input.touch.count = down ? 1 : 0
        input.touch.pos.x = state[:x]
        input.touch.pos.y = state[:y]
        input.mouse.left.clicked = down
        mouse_move(state[:x], state[:y], input)
        nil
      end

      def on_complete
        case @step
        when nil
          @input.support_touch!
          @step = :down
          false
        when :down
          @step = :up
          false
        else
          done!
        end
      end
    end
  end
end