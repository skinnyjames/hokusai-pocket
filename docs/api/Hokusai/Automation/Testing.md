---
layout: doc
---
# module Testing <Badge type="info" text="public" />
Testing mixin for specs

## #with_app(klass, kwargs, &block) <Badge type="info" text="public" />

Spins up a live app class in window, and yields a [Hokusai::Automation::Client](/api/Hokusai/Automation/Client) and the app instance
<p>        to automate the application over localhost. The window is closed if the callback raises.</p>

#### Arguments

*  _klass_ - A [Hokusai::Block.class](/api/Hokusai/Block)
*  _kwargs_ - config options
   * :width - integer for app width
   * :height - integer for app height
   * :port - port (integer) for driver to automation over TCP
*  _block_ - A callback that yields a [Hokusai::Client](/api/Hokusai/Automation/Client) and [app instance](/api/Hokusai/Block)


