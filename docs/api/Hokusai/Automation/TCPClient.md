---
layout: doc
---
# class TCPClient <Badge type="info" text="public" />
A TCP transport to be used in [Hokusai::Automation::Client](/api/Hokusai/Automation/Client)
provides transport#request(command: String, data: Hash) and communicates with a TCPServer

## #initialize(host, port, kwargs, &block) <Badge type="info" text="public" />

<p>Initializer</p>

#### Arguments

*  _host_ - a TCP hostname (eg: "127.0.0.1")
*  _port_ - a TCP port (eg: 4666)
*  _kwargs_ - configuration options
   * :timeout - a request/connection timeout in seconds
*  _block_ - a callback triggered on reading a buffer. Used for fiber scheduling


## #close <Badge type="info" text="public" />

<p>Closes the connection</p>

### Returns

Returns nothing


## #request(command, data) <Badge type="info" text="public" />

<p>Process a driver command request</p>

#### Arguments

*  _command_ - One of Hokusai::Automation::ROUTES.keys (String)
*  _data_ - a hash of related command data

### Returns

Returns the value from the command (anything)


## #read <Badge type="warning" text="internal" />

<p>Read from TCP socket</p>

### Returns

Returns a hash { value: "some value" } or { error: "Some error message" }


## #connect <Badge type="warning" text="internal" />

<p>Connect to server on @host/@port</p>

### Returns

Returns TCPSocket


