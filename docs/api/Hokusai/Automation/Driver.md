---
layout: doc
---
# class Driver <Badge type="info" text="public" />
Driver used to automate Hokusai applications.  Run from the same process as the application
#### Examples

```ruby
transport = Hokusai::Automation::TCPServer.new("127.0.0.1", 4666)
driver = Hokusai::Automation::Driver.new(transport)
driver.serve
#
command = Hokusai::Automation::DriverCommands::Locate.new({ selector: "#container"})
driver.execute(command)
driver.complete
driver.results[command.request_id] # => the command result
driver.stop
```


## #initialize(transport) <Badge type="info" text="public" />

<p>Initializer</p>

#### Arguments

*  _transport_ - a compatible transport [Hokusai::Automation::Server](/api/Hokusai/Automation/Server)


## #on_tick(&block) <Badge type="info" text="public" />

<p>sets a callback used for Fiber scheduling</p>

#### Arguments

*  _block_ - a callback

### Returns

Returns nothing


## #tick <Badge type="warning" text="internal" />

<p>Called from the backend after a frame render</p>

### Returns

Returns nothing


## #serve <Badge type="info" text="public" />

<p>Starts the transport</p>

### Returns

Returns nothing


## #stop <Badge type="info" text="public" />

<p>Stops the transport</p>

### Returns

Returns nothing


## #complete <Badge type="info" text="public" />

<p>Processes any completed commands and sets them to #results</p>

### Returns

Returns nothing


## #execute(command) <Badge type="info" text="public" />

<p>Adds a driver command to the queue to be executed</p>
<p>        Commands process one-by-one on each iteration of the UI loop.</p>
<p>        When a command is finished, its result will be populated in `#results`</p>

#### Arguments

*  _command_ - A [Hokusai::Automation::DriverCommands](/api/Hokusai/Automation/DriverCommands)

### Returns

Returns nothing


## #process(blocks, canvas, input) <Badge type="warning" text="internal" />

<p>Process a command with the given UI state</p>
<p>          Results will added to the results hash and picked up by the current server request</p>

#### Arguments

*  _blocks_ - a tuple containing a block and its parent
*  _canvas_ - the current canvas being painted
*  _input_ - the application input state for this loop iteration


