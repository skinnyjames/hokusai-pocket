module Hokusai
  class Font
    def self.from_ext(path, size, codepoints = nil)
      new(path, size, codepoints: codepoints)
    end

    def self.from(path, size)
      new(path, size)
    end

    def initialize(path, size, codepoints: nil)
      @path = path
      @size = size
      @codepoints = codepoints
    end

    # Backend Font is an internal C implementation
    def value
      @font ||= Hokusai::Backend::Font.from_ext(@path, @size, @codepoints)
    end
  end
end