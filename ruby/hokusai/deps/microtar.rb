require_relative "./microtar/posix_header"
require_relative "./microtar/pax_header"

module Hokusai
  module Deps
    # Public: Class to extract an uncompressed tarball
    #         Adapted for MRuby from Minitar's implementation
    #         https://github.com/halostatue/minitar/blob/main/lib/minitar.rb
    class Microtar
      # The base class for any Minitar error.
      Error = Class.new(::StandardError)
      # Raised when a wrapped data stream class is not seekable.
      NonSeekableStream = Class.new(Error)
      # The exception raised when operations are performed on a stream that has previously
      # been closed.
      ClosedStream = Class.new(Error)
      # The exception raised when a filename exceeds 256 bytes in length, the maximum
      # supported by the standard Tar format.
      FileNameTooLong = Class.new(Error)
      # The exception raised when a data stream ends before the amount of data expected in the
      # archive's PosixHeader.
      UnexpectedEOF = Class.new(Error)
      # The exception raised when a file contains a relative path in secure mode (the default
      # for this version).
      SecureRelativePathError = Class.new(Error)
      # The exception raised when an entry name cannot be safely written on the current
      # platform (for example, a name containing `:` on Windows, which may address an NTFS
      # alternate data stream).
      UnsafeFileNameError = Class.new(Error)
      # The exception raised when a file contains an invalid POSIX header.
      InvalidTarStream = Class.new(Error)

      class Reader
        include Enumerable

        module InvalidEntryStream
          def read(*) = raise Microtar::ClosedStream

          def getc = raise Microtar::ClosedStream

          def rewind = raise Microtar::ClosedStream

          def closed? = true # :nodoc:
        end

        class EntryStream
          PosixHeader::FIELDS.each do |field|
            attr_reader field.to_sym
          end

          def initialize(header, io)
            @io = io
            @name = header.name
            @mode = header.mode
            @uid = header.uid
            @gid = header.gid
            @size = header.size
            @mtime = header.mtime
            @checksum = header.checksum
            @typeflag = header.typeflag
            @linkname = header.linkname
            @magic = header.magic
            @version = header.version
            @uname = header.uname
            @gname = header.gname
            @devmajor = header.devmajor
            @devminor = header.devminor
            @prefix = header.prefix
            @read = 0
            @orig_pos = @io.pos
          end

          # Reads `len` bytes (or all remaining data) from the entry. If `out_string`
          # is provided, the read data is stored there instead of allocating a new
          # string. Returns `nil` if there is no more data to read.
          def read(len = nil, out_string = nil)
            return nil if @read >= @size

            len ||= @size - @read
            max_read = [len, @size - @read].min

            ret =
              if out_string
                @io.read(max_read, out_string)
              else
                @io.read(max_read)
              end

            @read += ret.bytesize
            ret
          end

          def getc
            return nil if @read >= @size
            ret = @io.getc
            @read += 1 if ret
            ret
          end

          # Returns `true` if the entry represents a directory.
          #
          # This is primarily controlled by #typeflag `5`, but if the #typeflag is `0` or `\0`,
          # filenames that end with a forward slash (`/`) will be treated as directories for
          # compatibility purposes.
          def directory?
            case @typeflag
            when "5"
              true
            when "0", "\0"
              @name.end_with?("/")
            else
              false
            end
          end

          # Returns `true` if the entry represents a plain file.
          def file?
            (@typeflag == "0" || @typeflag == "\0") && !@name.end_with?("/")
          end

          # Returns `true` if the current read pointer is at the end of the EntryStream data.
          def eof? = @read >= @size

          # Returns the current read pointer in the EntryStream.
          def pos = @read

          alias_method :bytes_read, :pos

          # Sets the current read pointer to the beginning of the EntryStream.
          def rewind
            @io.pos = @orig_pos
            @read = 0
          end

          # Returns the full and proper name of the entry.
          def full_name
            if @prefix != ""
              File.join(@prefix, @name)
            else
              @name
            end
          end

          # Returns false if the entry stream is valid.
          def closed? = false

          # Closes the entry.
          def close = invalidate

          private

          def invalidate
            extend InvalidEntryStream
          end
        end

        # With no associated block, Reader::open is a synonym for Reader::new. If the optional
        # code block is given, it will be passed the new _reader_ as an argument and the Reader
        # object will automatically be closed when the block terminates. In this
        # instance, Reader::open returns the value of the block.
        def self.open(io)
          reader = new(io)
          return reader unless block_given?

          # This exception context must remain, otherwise the stream closes on open even if
          # a block is not given.
          begin
            yield reader
          ensure
            reader.close
          end
        end

        # Creates and returns a new Reader object.
        def initialize(io)
          @io = io
          @init_pos = begin
            io.pos
          rescue
            nil
          end
        end

        # Iterates through each entry in the data stream.
        def each_entry
          return to_enum unless block_given?

          loop do
            return if @io.eof?

            header = Microtar::PosixHeader.from_stream(@io)
            raise Microtar::InvalidTarStream unless header.valid?
            return if header.empty?

            raise Microtar::InvalidTarStream if header.size < 0

            if header.long_name?
              name_block = (header.size / 512.0).ceil * 512

              long_name = @io.read(name_block).rstrip
              header = Microtar::PosixHeader.from_stream(@io)

              return if header.empty?
              header.long_name = long_name
            elsif header.pax_header? || header.global_pax_header?
              pax_attributes = {}

              # Consecutive extended headers replace one another: only the last one applies to
              # the next entry (matching GNU tar and `bsdtar` / `libarchive`). Global headers
              # (`g`) are skipped without being read.
              while header.pax_header? || header.global_pax_header?
                if header.global_pax_header?
                  skip_bytes((header.size / 512.0).ceil * 512)
                else
                  pax_attributes = Microtar::PaxHeader.from_stream(@io, header).attributes
                end

                header = Microtar::PosixHeader.from_stream(@io)
                return if header.empty?

                raise Microtar::InvalidTarStream unless header.valid?
                raise Microtar::InvalidTarStream if header.size < 0
              end

              pax_size = Microtar::PaxHeader.new(pax_attributes).size
              header.size = pax_size if pax_size
            end

            entry = EntryStream.new(header, @io)
            size = entry.size

            yield entry

            skip = (512 - (size % 512)) % 512
            try_seek(size - entry.bytes_read)

            @io.read(skip) # discard trailing zeros
            # make sure nobody can use #read, #getc or #rewind anymore
            entry.close
          end
        end

        alias_method :each, :each_entry

        # Returns `false` if the reader is open (it never closes).
        def closed? = false

        def close = nil

        private

        # Skips `bytes` bytes of the stream without retaining them, seeking when the stream
        # supports it and reading in bounded chunks otherwise. Raises Microtar::UnexpectedEOF if
        # the stream ends before or immediately after the skipped data, since a header must
        # always follow.
        def skip_bytes(bytes)
          try_seek(bytes)
  
          raise Microtar::UnexpectedEOF if @io.eof?
        end

        def try_seek(bytes)
          @io.seek(bytes, IO::SEEK_CUR)
        rescue RangeError
          # This happens when skipping the large entry and the skipping entry size exceeds
          # maximum allowed size (varies by platform and underlying IO object).
          max = 2147483647
          skipped = 0
          while skipped < bytes
            to_skip = [bytes - skipped, max].min
            @io.seek(to_skip, IO::SEEK_CUR)
            skipped += to_skip
          end
        end
      end
    end
  end
end