---
layout: doc
---
# class TCPServer < Server <Badge type="info" text="public" />
A TCPServer to be used as a transport in [Hokusai::Automation::Driver](/api/Hokusai/Automation/Driver)

## #initialize(host, port, kwargs) <Badge type="info" text="public" />

<p>initializer</p>

#### Arguments

*  _host_ - a TCP hostname (eg: "127.0.0.1")
*  _port_ - a TCP port (eg: 4666)
*  _kwargs_ - configuration options
   * :timeout - a request/connection timeout in seconds


## #start(driver) <Badge type="info" text="public" />

<p>Starts the TCPServer</p>

#### Arguments

*  _driver_ - a [Hokusai::Automation::Driver](/api/Hokusai/Automation/Driver)

### Returns

Returns nothing


## #stop <Badge type="info" text="public" />

<p>Stops this server</p>

### Returns

Returns nothing


## #respond(connection, hash) <Badge type="warning" text="internal" />

<p>Writes hash to a connected socket</p>

#### Arguments

*  _connection_ - the connected TCPSocket
*  _hash_ - a payload (hash) to be written as newline delimited json

### Returns

Returns nothing


## #poll <Badge type="warning" text="internal" />

<p>Polls this server and all connected sockets for IO readiness.</p>
<p>          If the server is ready, accept a socket and add it to the connections.</p>
<p>          If a socket is ready, process the incoming command</p>

### Returns

Returns nothing


