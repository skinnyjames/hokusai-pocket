---
layout: doc
---
# class Client 


## #initialize(transport) <Badge type="info" text="public" />

<p>Initializer</p>

#### Arguments

*  _transport_ - a compatible transport


## #make_request(command, data) <Badge type="warning" text="internal" />

<p>Makes a request across the transport</p>

#### Arguments

*  _command_ - One of Hokusai::Automation::ROUTES.keys (String)
*  _data_ - a hash of related command data

### Returns

Returns the value from the command (anything)


## #close <Badge type="info" text="public" />

<p>Closes the transport</p>

### Returns

Returns nothing


## #block(selector, &block) <Badge type="info" text="public" />

<p>Locates a Hokusai::Block by it's node selector</p>

#### Arguments

*  _selector_ - a Node/Ast selector string
*  _block_ - a callback that yields the located Client::Block

### Returns

Returns Client::Block if no callback provided


## #blocks <Badge type="info" text="public" />

<p>alias for block</p>


