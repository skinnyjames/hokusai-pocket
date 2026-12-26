module Hokusai
  module Automation
    BUFFER_SIZE = 4096

    # Public: Base server interface
    #         Should be able to start, process [Driver](/api/Hokusai/Automation/Driver) commands, and stop.
    class Server
      # Public: starts the server
      #
      # driver - A [Hokusai::Automation::Driver](/api/Hokusai/Automation/Driver)
      #
      # Returns nothing
      def start(driver); end

      # Public: Stops the server
      #
      # Returns nothing
      def stop; end
      
      # Public: Poll for new messages, used in [Driver#tick](/api/Hokusai/Automation/Driver#tick)
      #
      # Returns nothing
      def poll; end
    end

    # Public:  A TCP transport to be used in [Hokusai::Automation::Client](/api/Hokusai/Automation/Client)
    #         provides transport#request(command: String, data: Hash) and communicates with a TCPServer
    class TCPClient
      attr_reader :timeout, :host, :port

      # Public: Initializer
      #
      # host - a TCP hostname (eg: "127.0.0.1")
      # port - a TCP port (eg: 4666)
      # kwargs - configuration options
      #          :timeout - a request/connection timeout in seconds
      # block - a callback triggered on reading a buffer.  Used for fiber scheduling
      def initialize(host, port, timeout: 5, &wait)
        @host = host
        @port = port
        @timeout = timeout
        Log.debug { "connecting to client"}
        @socket = connect
        Log.debug { "connected"}
        @on_wait = wait
      end

      # Public: Closes the connection
      #
      # Returns nothing
      def close
        @socket.close
      end

      # Public: Process a driver command request
      #
      # command - One of Hokusai::Automation::ROUTES.keys (String)
      # data - a hash of related command data
      # 
      # Returns the value from the command (anything)
      def request(command, data)
        Log.debug { "Sending: #{command}"}
        @socket.write({ "command" => command, "data" => data }.to_json + "\n")
        Log.debug { "Sent / Reading response"}
        response = read
        
        raise Automation::Error.new("#{command} timed out after #{timeout}s: #{data}") if response.nil?
        raise Automation::Error.new(response["error"].to_s) if response.key?("error")

        response["value"]
      end

      # Internal: Read from TCP socket
      #
      # Returns a hash { value: "some value" } or { error: "Some error message" }
      def read
        now = Hokusai.monotonic
        buffer = ""

        while Hokusai.monotonic - now < timeout
          begin
            if IO.select([@socket], nil, nil, 0).nil?
              @on_wait.call
              next
            end

            Log.debug { "Client reading response" }
            data = @socket.recv(BUFFER_SIZE)
            if data.nil? || data.empty?
              raise Automation::Error.new("Server closed the connection")
              return 
            end

            buffer += data
            if data =~ /\n$/
              return JSON.parse(buffer)
            end
          rescue StandardError => ex
            Log.error { ex.message}
          end
        end
      end

      # Internal: Connect to server on @host/@port
      #
      # Returns TCPSocket
      def connect
        now = Hokusai.monotonic
        while Hokusai.monotonic - now < timeout
          begin
            return TCPSocket.new(host, port)
          rescue StandardError => ex
          end
        end

        raise Hokusai::Error.new("Could not connect to #{host}:#{port} in #{timeout} seconds.  #{ex.message}")
      end
    end

    # Public: A TCPServer to be used as a transport in [Hokusai::Automation::Driver](/api/Hokusai/Automation/Driver)
    class TCPServer < Server
      attr_reader :host, :port, :queue, :timeout, :connections, :driver

      # Public: initializer
      #
      # host - a TCP hostname (eg: "127.0.0.1")
      # port - a TCP port (eg: 4666)
      # kwargs - configuration options
      #          :timeout - a request/connection timeout in seconds
      def initialize(host, port, timeout: 5)
        @host = host
        @port = port
        @timeout = timeout
        @socket = nil
        @queue = {}
        @connections = {}
      end

      # Public: Starts the TCPServer
      #
      # driver - a [Hokusai::Automation::Driver](/api/Hokusai/Automation/Driver)
      #
      # Returns nothing
      def start(driver)
        Log.debug { "Starting server @ #{host}:#{port}"}
        @socket = ::TCPServer.new(host, port)
        @driver = driver
      end

      # Public: Stops this server
      #
      # Returns nothing
      def stop
        Log.debug { "Stopping server"}

        @connections.keys.each(&:close)
        @socket&.close
        @socket = nil
        @queue = {}
      end

      # Internal: Writes hash to a connected socket
      #
      # connection - the connected TCPSocket
      # hash - a payload (hash) to be written as newline delimited json
      #
      # Returns nothing
      def respond(conn, hash)
        conn.write(hash.to_json + "\n")
      end

      def send_command(conn, data)
        body = JSON.parse(data[:buffer])
        name = body["command"]

        if name == "ready"
          Log.debug { "sending readiness response" }
          respond(conn, { value: true })
          data[:status] = :wait
          data[:request] = nil
          data[:buffer] = ""
        end

        if klass = Automation::ROUTES[name]
          command = klass.new(body["data"].map {|k,v| [k.to_sym, v]}.to_h)

          driver.execute(command)
          data[:request] = command.request_id
          data[:status] = :pending
        end
      end

      # Internal: Polls this server and all connected sockets for IO readiness.
      #           If the server is ready, accept a socket and add it to the connections.
      #           If a socket is ready, process the incoming command
      # 
      # Returns nothing
      def poll
        return if @socket.nil?

        connections.each do |conn, data|
          case data[:status]
          when :start
            send_command(conn, data)
          when :pending
            if result = driver.results[data[:request]]
              _, value = result
              if value.is_a?(Automation::Error)
                respond(conn, { error: value.message })
              else
                respond(conn, { value: value })
              end

              data[:status] = :wait
              data[:response] = nil
              data[:buffer] = ""
            end
          end
        end

        if sockets = IO.select([@socket, *connections.keys], nil, nil, 0)
          sockets[0].each do |socket|
            if @socket == socket
              Log.debug { "Incoming connection" }

              conn = @socket.accept
              connections[conn] = { buffer: "", status: :wait }

              next
            end

            Log.debug { "Connection ready to read"}
            conn = socket

            if (data = conn.recv(BUFFER_SIZE)) && connections[conn][:status] == :wait
              connections[conn][:buffer] += data

              if data =~ /\n$/
                Log.debug { "Recieved all data: #{connections[conn][:buffer]}"}
                connections[conn][:status] = :start

              end
            end
          end
        end
      rescue StandardError => ex
        Log.error { ex.message }
      end
    end
  end
end
