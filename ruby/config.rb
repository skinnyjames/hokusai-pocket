# Flags to pass to Hokusai::Backend::Config
# Example:
# ```ruby
# Hokusai::Backend.run(App) do |config|
#   config.config_flags = HP_FLAG_WINDOW_RESIZABLE | HP_FLAG_VSYNC_HINT
# end
# ```
HP_FLAG_VSYNC_HINT = 64                  # Set to try enabling V-Sync on GPU
HP_FLAG_FULLSCREEN_MODE = 2              # Set to run program in fullscreen
HP_FLAG_WINDOW_RESIZABLE = 4             # Set to allow resizable window
HP_FLAG_WINDOW_UNDECORATED = 8           # Set to disable window decoration (frame and buttons)
HP_FLAG_WINDOW_HIDDEN = 128              # Set to hide window
HP_FLAG_WINDOW_MINIMIZED = 512           # Set to minimize window (iconify)
HP_FLAG_WINDOW_MAXIMIZED = 1024          # Set to maximize window (expanded to monitor)
HP_FLAG_WINDOW_UNFOCUSED = 2048          # Set to window non focused
HP_FLAG_WINDOW_TOPMOST = 4096            # Set to window always on top
HP_FLAG_WINDOW_ALWAYS_RUN = 256          # Set to allow windows running while minimized
HP_FLAG_WINDOW_TRANSPARENT = 16          # Set to allow transparent framebuffer
HP_FLAG_WINDOW_HIGHDPI = 8192            # Set to support HighDPI
HP_FLAG_WINDOW_MOUSE_PASSTHROUGH = 16384 # Set to support mouse passthrough, only supported when FLAG_WINDOW_UNDECORATED
HP_FLAG_BORDERLESS_WINDOWED_MODE = 32768 # Set to run program in borderless windowed mode
HP_FLAG_MSAA_4X_HINT = 32                # Set to try enabling MSAA 4X
HP_FLAG_INTERLACED_HINT = 65536          # Set to try enabling interlaced video format (for V3D)

def __hokusai_reload_binding
  Hokusai::Backend.instance_variable_set(:@running, true)
  binding
end

module Hokusai
  # A class for traversing a hokusai-pocket project
  # Yields every file that's required (depth-first)
  class Reloader
    def initialize(file_path, document = File.read(file_path))
      @file_path = file_path
      @document = document        
    end

    def traverse(&block)
      file_path_dir = File.dirname(@file_path)

      @document.gsub(/(?:require_relative\s+["'](.*)["'])/) do |path|
        base_path = Pathname.new(@file_path)
        path = Pathname.new("#{path.gsub(/require_relative\s+["']/, "").chop}.rb")
        resolved_path = Pathname.join(File.dirname(base_path.to_s), path).to_s

        block.call resolved_path

        Reloader.new(resolved_path).traverse(&block)
      end
    end
  end

  # Public: Runs a [Hokusai::Block](/api/Hokusai/Block) as a Game / Application
  #         Used by the C/MRuby/Raylb backend
  #
  # Examples
  #
  # Hokusai::Backend.run(BonziBuddy) do |config|
  #   config.title = "BonziBuddy reloaded"
  #   config.width = 500
  #   config.height = 500
  #   #
  #   # need to set at least one font if using text
  #   config.after_load do
  #     Hokusai.fonts.register "default", Hokusai::Backend::Font.default
  #     Hokusai.fonts.activate "default"
  #   end
  # end
  class Backend
    # Public: Run a hokusai-pocket app.  Blocking until app is exited.
    #
    # klass - a Hokusai::Block.class
    # block - a callback to configure the application
    def self.run(klass, &block)
      return if @running

      backend = new do |config|
        block.call(config)
      end

      backend.run(klass.mount)
    end

    # Internal: Hook for Hokusai::Deps::Loader to register assets
    # 
    ## block - a callback to register assets
    def self.on_dependency_assets(&block)
      (@on_dependency_assets ||= []) << block
    end

    # Internal: Called from C layer to register assets
    def self.load_dependency_assets
      @on_dependency_assets&.each(&:call)
    end

    attr_reader :app, :config

    # Internal: constructor for Backend
    # 
    # block - a callback that yields [Backend::Config](/api/Hokusai/Backend/Config)
    def initialize
      @config = Backend::Config.new
      
      yield @config
    end

    # Public: Configure the properties of a hokusai pocket app
    #         Set config flags, fps, title, and register assets.
    #         Passed as a callback parameter to [Hokusai::Backend.run](/api/Hokusai/Backend#run)
    class Config
      # Public: Set the width of the window on load
      #
      # value - The window pixel width (Integer)
      attr_accessor :width

      # Public: Set the height of the window on load
      #
      # value - The window pixel height (Integer)
      attr_accessor :height

      # Public: Set the desired frame rate (frames per second)
      #
      # value - The frames per second (Integer)
      attr_accessor :fps

      # Public: Set the title of the window
      #
      # value - The title of the window (String)
      attr_accessor :title

      # Public: Set any config flags for the window
      #
      # value - A union of HP_FLAG_*
      #
      # Examples
      #
      #   Hokusai::Backend.run(App) do |config|
      #     config.config_flags = HP_FLAG_VSYNC_HINT | HP_FLAG_WINDOW_RESIZABLE
      #   end
      #   # configures window to be resizable and sync frame rate with monitor
      attr_accessor :config_flags

      # Public: Set if application should pause rendering until an event comes through
      #
      # value - a boolean (false to turn off event waiting)
      attr_accessor :event_waiting

      # Public: Set if the application should draw the FPS in the top left corner
      #
      # value - true to draw FPS
      attr_accessor :draw_fps

      # Public: Set if the application should log to stdout
      #         Note LOG_LEVEL env var can be set to filter logging
      #
      # value - true to log
      attr_accessor :log

      # Public: Accessor to toggle audio (default false)
      #
      # value - true to use audio
      attr_accessor :audio

      # Public: Accessor to toggle touch input handling (default false)
      #
      # value - true to use touch events
      attr_accessor :touch

      # Public: Accessor to toggle voice / speech control
      #         When on can use voice control.
      # 
      # value - true to use voice
      attr_accessor :voice

      # Public: Accessor to set speech TTS output
      #         When on, can use [Hokusai.speak](/api/Hokusai.html#speak)
      #
      # value - true to use speech output
      attr_accessor :speech

      # Public: Accessor to set the model path for the embedded whisper.cpp library
      #         (Note: Can download with `hokusai-pocket voice-assets`)
      # 
      # value - path to model (String)
      attr_accessor :voice_model_path

      # Public: Accessor to toggle accessibility controls
      #
      # value - true to use voice accessibility
      attr_accessor :voice_accessibility

      # Public: Accessor to set the hot key which enables voice control
      # 
      # value - One of the following symbols :apostrophe | :comma | :minus | :period | :slash | :zero | :one | :two | :three | :four | :five | 
      #                              :six | :seven | :eight | :nine | :semicolon | :equal | :a | :b | :c | :d | :e | :f | 
      #                              :g | :h | :i | :j | :k | :l | :m | :n | :o | :p | :q | :r | :s | :t | :u | :v | :w | 
      #                              :x | :y | :z | :left_bracket | :backslash | :right_bracket | :grave | 
      #                              :space | :escape | :enter | :tab | :backspace | :insert | :delete | :right | :left | 
      #                              :down | :up | :page_up | :page_down | :home | :end | :caps_lock | :scroll_lock | 
      #                              :num_lock | :print_screen | :pause | :f1 | :f2 | :f3 | :f4 | :f5 | :f6 | :f7 | :f8 | :f9 | 
      #                              :f10 | :f11 | :f12 | :left_shift | :left_control | :left_alt | :left_super | :right_shift | 
      #                              :right_control | :right_alt | :right_super | :kb_menu | :kp_0 | :kp_1 | :kp_2 | :kp_3 | :kp_4 | 
      #                              :kp_5 | :kp_6 | :kp_7 | :kp_8 | :kp_9 | :kp_decimal | :kp_divide | :kp_multiply | :kp_subtract | 
      #                              :kp_add | :kp_enter | :kp_equal | :back | :menu | :volume_up | :volume_down
      attr_accessor :voice_accessibility_hot_key

      # Public: Accessor to set accessibility hot key type (default: toggle)
      #         Note: Only :toggle is currently supported.
      #
      # value - one of the following symbols :toggle | :hold
      attr_accessor :voice_accessibility_hot_key_type

      # Public: Accessor to set any hot key modifiers. (Not implemented)
      # 
      # value - an array containing one or more of the following values (:control, :shift, :super, :alt)
      attr_accessor :voice_accessibility_hot_key_modifiers



      attr_accessor :window_state_flags,
                  :automation_driver, :background, :after_load_cb,
                  :host, :port, :automated, :on_reload_proc

      def initialize
        @voice = false
        @width = 500
        @height = 500
        @fps = 60
        @audio = true
        @draw_fps = false
        @title = "(Unknown Title)"
        @config_flags = HP_FLAG_WINDOW_RESIZABLE | HP_FLAG_VSYNC_HINT
        @window_state_flags = HP_FLAG_WINDOW_RESIZABLE
        @automation_driver = nil
        @background = Hokusai::Color.new(255, 255, 255)
        @after_load_cb = nil
        @automated = false
        @on_reload_proc = nil
        @event_waiting = true
        @touch = false
        @log = false
        @voice = false
      end

      # Public: Shortcut method for configuring accessibility options.
      #         Automatically sets voice and audio to `true`
      #    
      # block - a callback to set the following props [:model_path, :hot_key, :hot_key_type, :hot_key_modifiers]
      # 
      # Examples
      #   
      #   Hokusai::Backend.run(App) do |config|
      #     config.accessibility do |aconig|
      #       aconfig.model_path = "assets/models/ggml-tiny.bin"
      #       aconfig.hot_key = :space
      #     end
      #   end
      #
      def accessibility(&block)
        config = Struct.new('AccessibilityConfig', :model_path, :hot_key, :hot_key_type, :hot_key_modifiers).new
        block.call(config)

        self.audio = true
        self.voice = true
        self.speech = true
        self.voice_model_path = config.model_path || "assets/models/ggml-tiny.bin"
        self.voice_accessibility = true
        self.voice_accessibility_hot_key = config.hot_key || :right_shift
        self.voice_accessibility_hot_key_modifiers = config.hot_key_modifiers || [:ctrl]
        self.voice_accessibility_hot_key_type = config.hot_key_type || :toggle
      end

      def voice_accessibility_hot_key
        @voice_accessibility_hot_key || :right_shift
      end

      def voice_accessibility_hot_key_modifiers
        @voice_accessibility_hot_key_modifiers || [:ctrl]
      end

      def voice_accessibility_hot_key_type
        @voice_accessibility_hot_key_type || :toggle
      end

      def start_automation_driver
        automation_driver.serve
      end

      # Public: Automate this application using (automation_driver)
      #
      # automation_driver - a [Hokusai::Automation::Driver](/api/Hokusai/Automation/Driver) configured with a compatible transport.
      #                       see [Hokusai::Automation::TCPServer](/api/Hokusai/Automation/TCPServer)
      #
      # Examples
      #
      #   server = Hokusai::Automation::TCPServer.new("127.0.0.1", 4666)
      #   driver = Hokusai::Automation::Driver.new(server)
      #   #
      #   Hokusai::Backend.run(App) do |config|
      #     config.automate(driver)
      #   end
      #   #
      #   # in a another process, for example
      #   transport = Hokusai::Automation::TCPClient.new("127.0.0.1", 4666)
      #   client = Hokusai::Automation::Client.new(transport)
      #   #
      #   client.block("#button", &:click)
      #   p client.block("#page").prop("content") # => "Clicked!"
      #
      def automate(automation_driver)
        if driver = automation_driver
          self.event_waiting = false
          self.automated = true
          self.automation_driver = driver
        end
      end

      # Public: Called after the OpenGL context is established.
      # This is the place to register assets which depend on the GPU
      #
      # block - a callback to run code after an OpenGL window is established
      # 
      # Examples
      #
      #   Hokusai::Backend.run(App) do |config|
      #     config.after_load do
      #       Hokusai.fonts.register "default", Hokusai::Backend::Font.default
      #     end
      #   end
      # 
      # Returns nothing.
      def after_load(&block)
        self.after_load_cb = block
      end

      # Public: Sets hot reload entypoint (should probably be same as the app entrypoint)
      #         Note: for best results, also set `event_waiting = false`
      #
      # entrypoint - the file path to watch
      #
      # Returns nothing.
      def hot_reload=(entrypoint)
        @mtimes = {}
        topper = File.expand_path(entrypoint)

        unless File.exist?(topper)
          raise ConfigError.new("hot_reload: #{topper} not found (cwd: #{Dir.pwd})")
        end
  
        on_reload do
          reload = false

          files = [topper]
          begin
            Reloader.new(topper).traverse { |file| files << file }
          rescue
            next false 
          end

          files.each do |file|
            mtime = begin
              File::Stat.new(file).mtime
            rescue
              next
            end

            if !@mtimes[file]
              @mtimes[file] = mtime
            elsif @mtimes[file] < mtime
              reload = true
              begin
                eval RubyResolver.new(file).code, __hokusai_reload_binding
              rescue SyntaxError, StandardError => e
                puts "reload failed: #{e.message}"
                next false
              end

              @mtimes[file] = mtime
            end
          end

          reload
        end
      end

      # Internal: Used by hot_reload= to set the reload logic
      def on_reload(&block)
        @on_reload_proc = block
      end
    end
  end
end
