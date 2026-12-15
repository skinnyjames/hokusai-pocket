---
layout: doc
---
# class Server <Badge type="info" text="public" />
Base server interface
Should be able to start, process [Driver](/api/Hokusai/Automation/Driver) commands, and stop.

## #start(driver) <Badge type="info" text="public" />

<p>starts the server</p>

#### Arguments

*  _driver_ - A [Hokusai::Automation::Driver](/api/Hokusai/Automation/Driver)

### Returns

Returns nothing


## #stop <Badge type="info" text="public" />

<p>Stops the server</p>

### Returns

Returns nothing


## #poll <Badge type="info" text="public" />

Poll for new messages, used in [Driver#tick](/api/Hokusai/Automation/Driver#tick)

### Returns

Returns nothing


