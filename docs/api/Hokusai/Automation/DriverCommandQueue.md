---
layout: doc
---
# class DriverCommandQueue <Badge type="warning" text="internal" />
A queue of DriverCommands
The queue is processed async on each iteration of the event loop

## #completed(results) <Badge type="warning" text="internal" />

<p>Process any completed commands and add results to provided hashmap</p>

#### Arguments

*  _results_ - a hashmap to set results to

### Returns

Returns nothing


## #process(blocks, canvas, input) <Badge type="warning" text="internal" />

<p>Processes any availabe commands in the queue</p>

#### Arguments

*  _blocks_ - An array/tuple of [block, parent]
*  _canvas_ - a Hokusai::Canvas
*  _input_ - a Hokusai::Input

### Returns

Returns a Tuple containing the command and it's wrapped return value


