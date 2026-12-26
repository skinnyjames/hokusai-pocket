module Hokusai
  # Public: Handles all tasks related to automation of an app for use in tests or otherwise.
  module Automation
  end
end

require_relative "./automation/constants"
require_relative "./automation/driver"
require_relative "./automation/client"
require_relative './automation/server'

module Hokusai
  module Automation
    # Public: Testing mixin for specs
    module Testing
      # Public: Spins up a live app class in window, and yields a [Hokusai::Automation::Client](/api/Hokusai/Automation/Client) and the app instance
      #         to automate the application over localhost. The window is closed if the callback raises.
      #
      # klass - A [Hokusai::Block.class](/api/Hokusai/Block)
      # kwargs - config options
      #             :width - integer for app width
      #             :height - integer for app height
      #             :port - port (integer) for driver to automation over TCP
      # block - A callback that yields a [Hokusai::Client](/api/Hokusai/Automation/Client) and [app instance](/api/Hokusai/Block)
      def with_app(klass, width: 500, height: 500, port: 4333, &block)
        app = klass.mount
        server = Hokusai::Automation::TCPServer.new("127.0.0.1", port)
        driver = Hokusai::Automation::Driver.new(server)
        result = nil
        test = Fiber.new do
          begin
            client = Hokusai::Automation::TCPClient.new("127.0.0.1", port) do 
              Fiber.yield
            end
            block.call(Hokusai::Automation::Client.new(client), app)
          rescue StandardError => ex
            result = ex
          ensure
            Hokusai.close_window
          end
        end

        driver.on_tick do
          test.resume if test.alive?
        end

        backend = Hokusai::Backend.new do |config|
          config.width = width
          config.height = height
          config.event_waiting = false
          config.automate(driver)
          config.after_load do
            Hokusai.fonts.register "default", Hokusai::Backend::Font.default if Hokusai.fonts.fonts["default"].nil?
            Hokusai.fonts.activate "default"
          end
        end

        backend.run(app)

        raise result if result
      ensure
        driver&.stop
      end
    end

    ROUTES = {
      "locate"     => DriverCommands::Locate,
      "invoke"     => DriverCommands::Invoke,
      "attribute"  => DriverCommands::GetAttribute,
      "click"      => DriverCommands::TriggerMouseClick,
      "mouseup"    => DriverCommands::TriggerMouseUp,
      "drag"       => DriverCommands::TriggerMouseDrag,
      "hover"      => DriverCommands::TriggerMouseHover,
      "mousedown"  => DriverCommands::TriggerMouseDown,
      "mousemove"  => DriverCommands::TriggerMouseMove,
      "mousewheel" => DriverCommands::TriggerMouseWheel,
      "keyboard"   => DriverCommands::TriggerKeyboard,
      "tap"        => DriverCommands::TriggerTap,
    }
  end
end