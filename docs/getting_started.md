---
next:
  text: Application Anatomy
  link: /anatomy.md
---
# Getting started

## Installation

The easiest way to get started with hokusai-pocket is to download the binary from the [releases](https://github.com/skinnyjames/hokusai-pocket/releases) page.
The binary can run or publish applications, as well as rebuild itself with different configurations.

## Building from source

Building from source is an excellent way to test modifications to the C code or to modify the build.

To build the hokusai-pocket binary from source, first you'll need a copy of [barista](https://github.com/skinnyjames/mruby-bin-barista/releases/tag/0.3.1) for
your platform.

Then, in this source directory, run: `barista @desktop` to build a copy of `hokusai-pocket` for your host system.
The binary will be located in `bin`

Barista will build the project with it's dependencies, which are cached on subsequent builds.

### Common prerequisites

* make
* automake
* CMake
* gcc/clang
* mingw for windows builds
* ruby/rake (for MRuby build)
* git
* wget

x86_64 Linux builds also need

* libtool 
* libasound2-dev 
* libgl1-mesa-dev 
* libglu1-mesa-dev 
* libx11-dev 
* libxi-dev 
* libxrandr-dev 
* mesa-common-dev 
* xorg-dev

## Running your first program

Let's try it out with an application.  Open a new file at `counter.rb`, and paste the following code.

```ruby
# counter.rb
class Counter < Hokusai::Block
 template <<-EOF
 [template]
   hblock
     label {
       size="190"
       :content="count.to_s"
       :color="count_color"
     }
   hblock
     vblock { @click="increment" :background="BLUE"}
       label { content="Add" }
     vblock { @click="decrement":background="RED" }
       label { content="Subtract" }
 EOF

 uses(
   vblock: Hokusai::Blocks::Vblock,
   hblock: Hokusai::Blocks::Hblock,
   label: Hokusai::Blocks::Text,
 )

  RED = [244, 0, 0]
  BLUE = [0, 0, 244]

  attr_accessor :count

  def count_positive = count > 0
  def increment(event) = self.count += 1
  def decrement(event) = self.count -= 1
  def count_color = count.negative? ? RED : BLUE

  def initialize(**args)
    @count = 0

    super
  end
end

Hokusai::Backend.run(Counter) do |config|
  config.title          = "Counter"
  config.width          = 550
  config.height         = 500
  config.hot_reload     = "counter.rb"
  config.event_waiting  = false
  config.after_load do
    Hokusai.fonts.register "default", Hokusai::Backend::Font.default
    Hokusai.fonts.activate "default"
  end
end
```

Now, you can use the binary to run this program.
* `hokusai-pocket run:target=counter.rb`

You should see something like

<video controls>
  <source src="./images/counter.mp4">
</video>

Since we configured the application to use hot reloading, you can also edit the app and it will update in real time.

# Installing dependencies

The `hokusai-pocket` binary ships with the ability to fetch and install remote dependencies.

Fetched dependencies are picked up automatically by `hokusai-pocket run`

## Writing a dependency

For an example, let's assume this repo structure located at the github project `skinnyjames/test`

```
/src
  test.rb
/assets
  font.ttf
Pocketfile
```

Notice the file `Pocketfile`.  This will be a ruby file where the project can declare 

* imports (other projects it depends on)
* exports (its entrypoint and any assets)

Here's what it looks like.

```ruby
# Pocketfile
export Test do
  entrypoint "src/test.rb"

  assets do
    font "body", "assets/font.ttf", size: 120
  end
end
```

```ruby
# src/test.rb
# a block that draws white text on a red background.
module Test
  class MakeItRed < Hokusai::Block
    template <<-EOF
    [template]
      virtual
    EOF

    computed! :content

    def render(canvas)
      draw do
        rect(canvas.x, canvas.y, canvas.width, canvas.height) do |command|
          command.color = Hokusai::Color.new(222,0,0)
        end

        text(content, canvas.x + canvas.width / 2.0, canvas.y + canvas.height / 2.0) do |command|
          command.color = Hokusai::Color.new(222,222,222)
          # font will be auto registered under our export namespace
          command.font = Hokusai.fonts.get("Test/body")
        end
      end
    end
  end
end
```

## Using a dependency

Beautiful.  Let's use it by declaring our own `Pocketfile`

```ruby
# our Pocketfile
import do
  remote github: "skinnyjames/test", branch: "testing"
end
```

Now, `hokusai-pocket install` will fetch and unpack this dependency into a folder called `compositions`

We can automatically use it in our application via `Hokusai.deps`

```ruby
# Our local app.rb
class App < Hokusai::Block
  template do
    child(Hokusai.deps.Test.MakeItRed) do
      prop :content do
        "Yeahhhhhh"
      end
    end
  end
end

# Note we don't have to declare any font assets for rendering our dependency.
# They are automatically loaded.
Hokusai::Backend.run(App) do |config|
  config.title = "Dependency Example"
end
```

`hokusai-pocket run:target=app.rb` should read the manifests from `compositions/` and automatically load the dependencies into your application.
