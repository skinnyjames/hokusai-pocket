module Hokusai::Automation
  module DriverCommands
    class TriggerKeyboard < Base
      attr_reader :exception

      def initialize(state)
        @exception = nil

        super
      end

      def location
        state[:uuid]
      end

      def keys
        @keys ||= KeysTranscoder.decode(state[:keys])
      end

      def on_complete
        return false unless keys.empty?

        done!
        exception || true
      end

      def execute(blocks, canvas, input)
        return unless matches_block(blocks[0])

        Log.info { "Trigger keypress on #{blocks[0].class}" }

        unless @clicked
          mouse_center(canvas, input)
          input.mouse.left.clicked = true
          @clicked = true
          return
        end

        decode_key = keys.shift

        begin
          key_results = to_hml_keygroup(decode_key)

          input.keyboard.reset

          key_results.each do |key|
            Log.info { "populating #{key}"}

            input.keyboard.set(key, true)
          end
        rescue ::Hokusai::Automation::Error => ex
          keys.clear
          self.exception = ex
          
          done!
        end
      end

      # Transforms a DecodedKey to an array of `LibHokusai::HmlInputKey`
      def to_hml_keygroup(decode_key)
        key_group = []

        case decode_key
        when Array
          decode_key.each do |key|
            if hml_key = CODE_TO_HML_KEY[key]
              if key =~ /[A-Z]/
                key_group << :left_shift
              end
                key_group << hml_key
              # end
            else
              raise ::Hokusai::Automation::Error.new("Error translating key to HmlInput: #{key} not found")
            end
          end
        else
          if hml_key = CODE_TO_HML_KEY[decode_key]
            if decode_key =~ /[A-Z]/
              key_group << :left_shift
            end
              key_group << hml_key
            # end
          else
            raise ::Hokusai::Automation::Error.new("Error translating key to HmlInput: #{key} not found")
          end
        end

        key_group
      end

      def to_hml_keys
        hml_keys = []

        keys.each do |decode_key|
          hml_keys << to_hml_keygroup(decode_key)
        end

        hml_keys
      end
    end
  end
end