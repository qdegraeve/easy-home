require "net/http"
require "zlib"

module RecipeImport
  # Reads the page of a recipe on another site, for an address chosen by a member (docs/conception/cuisine.md, § 7).
  # The server must not become a way into its own network, so:
  #
  # - only http and https, on their ports (80 and 443), with no user name in the address;
  # - the name is resolved here, every address it gives must be a public unicast one (PublicAddress), and the
  #   connection is made to that verified address, never to a second resolution that a trapped DNS could change. The
  #   name stays the one of the address for the rest: Net::HTTP#ipaddr= connects to the IP, while the TLS handshake
  #   (SNI) and the check of the certificate (post_connection_check) still use the host name;
  # - 3 redirections at most, each one checked like the first address;
  # - 10 seconds for it all, 2 MB read as they come (and as they are inflated: gzip is decoded here, chunk by chunk,
  #   never by Net::HTTP), text/html only, no cookie, no proxy.
  #
  # Raises FetchError, whose code says why. Replaced by a fake adapter in tests.
  class Fetcher
    PORTS = [ 80, 443 ].freeze
    MAX_REDIRECTIONS = 3
    TOTAL_TIMEOUT_SECONDS = 10
    CONNECT_TIMEOUT_SECONDS = 5
    MAX_BYTES = 2 * 1024 * 1024
    MAX_URL_LENGTH = 2_000
    REDIRECTION_STATUSES = [ 301, 302, 303, 307, 308 ].freeze
    GZIP_ENCODINGS = [ "gzip", "x-gzip" ].freeze
    USER_AGENT = "EasyHome recipe import".freeze
    RESOLVER = ->(host) { Addrinfo.getaddrinfo(host, nil, nil, :STREAM).map(&:ip_address).uniq }

    # resolver: host => the addresses it gives. guard, ports and cert_store are there for the specs, which read a local
    # server to prove the connection goes to the verified address under the name of the address.
    def initialize(resolver: RESOLVER, guard: PublicAddress, ports: PORTS, cert_store: nil,
                   total_timeout: TOTAL_TIMEOUT_SECONDS)
      @total_timeout = total_timeout
      @resolver = resolver
      @guard = guard
      @ports = ports
      @cert_store = cert_store
    end

    def fetch(url)
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + @total_timeout
      uri = parse(url)

      (MAX_REDIRECTIONS + 1).times do
        outcome = read(uri, deadline)
        return Page.new(url: uri.to_s, body: outcome) if outcome.is_a?(String)

        uri = parse(URI.join(uri.to_s, outcome.to_s).to_s)
      end

      raise(FetchError, :unreachable)
    rescue URI::Error
      raise(FetchError, :invalid_url)
    end

    private

    def parse(url)
      raise(FetchError, :invalid_url) if url.to_s.length > MAX_URL_LENGTH

      uri = URI.parse(url.to_s.strip)
      unless uri.is_a?(URI::HTTP) && uri.hostname.present? && uri.userinfo.nil? && @ports.include?(uri.port)
        raise(FetchError, :invalid_url)
      end

      uri.fragment = nil
      uri
    end

    # The page (a String) or, for a redirection, the address it points to (a URI::Generic).
    def read(uri, deadline)
      addresses = verified_addresses(uri.hostname, deadline)
      failure = nil

      addresses.each do |address|
        return request(uri, address, deadline)
      rescue Net::OpenTimeout, SystemCallError, SocketError => error
        failure = error
      end

      raise(FetchError, :unreachable) if failure
    end

    def verified_addresses(host, deadline)
      addresses = Timeout.timeout(time_left(deadline)) { @resolver.call(host) }
      raise(FetchError, :unreachable) if addresses.empty?
      raise(FetchError, :refused_address) unless addresses.all? { |address| @guard.public?(address) }

      addresses
    rescue SocketError, SystemCallError, Timeout::Error
      raise(FetchError, :unreachable)
    end

    def request(uri, address, deadline)
      http = build_connection(uri, address, deadline)
      # read_timeout is per read: a server dripping its headers or its chunks would never hit it. The whole exchange
      # is bounded by what is left of the deadline.
      Timeout.timeout(time_left(deadline)) do
        http.start do |connection|
          connection.request(build_request(uri)) { |response| return interpret(response, uri, deadline) }
        end
      end
    # A failure to connect lets the next address be tried; once connected, any other failure ends the reading.
    rescue Net::OpenTimeout, SystemCallError, SocketError
      raise
    rescue Timeout::Error, OpenSSL::SSL::SSLError, EOFError, IOError, Net::ProtocolError, Net::HTTPBadResponse,
           Net::HTTPHeaderSyntaxError, Zlib::Error
      raise(FetchError, :unreachable)
    end

    # No proxy (p_addr nil): the verified address is the one connected to, whatever the environment says.
    def build_connection(uri, address, deadline)
      timeout = time_left(deadline)
      http = Net::HTTP.new(uri.hostname, uri.port, nil)
      http.ipaddr = address
      http.use_ssl = uri.scheme == "https"
      http.verify_mode = OpenSSL::SSL::VERIFY_PEER
      http.cert_store = @cert_store if @cert_store
      http.open_timeout = [ timeout, CONNECT_TIMEOUT_SECONDS ].min
      http.read_timeout = timeout
      http.write_timeout = timeout
      http
    end

    # Accept-Encoding is set here, so Net::HTTP does not decode the body itself: the size is checked on the way.
    def build_request(uri)
      Net::HTTP::Get.new(uri.request_uri).tap do |request|
        request["Accept"] = "text/html"
        request["Accept-Encoding"] = "gzip, identity"
        request["User-Agent"] = USER_AGENT
      end
    end

    def interpret(response, uri, deadline)
      case response.code.to_i
      when *REDIRECTION_STATUSES
        location = response["location"]
        raise(FetchError, :unreachable) if location.blank?

        URI.parse(location)
      when 200
        read_page(response, deadline)
      else
        raise(FetchError, :unreachable)
      end
    end

    def read_page(response, deadline)
      raise(FetchError, :not_html) unless response.content_type.to_s.casecmp?("text/html")
      raise(FetchError, :too_large) if response["content-length"].to_i > MAX_BYTES

      body = read_body(response, deadline)
      encode(body, response.type_params["charset"])
    end

    def read_body(response, deadline)
      encoding = response["content-encoding"].to_s.strip.downcase
      inflater = Zlib::Inflate.new(Zlib::MAX_WBITS + 16) if GZIP_ENCODINGS.include?(encoding)
      raise(FetchError, :unreachable) unless inflater || encoding.empty? || encoding == "identity"

      body = "".b
      append = lambda do |piece|
        body << piece
        raise(FetchError, :too_large) if body.bytesize > MAX_BYTES
      end
      received = 0
      response.read_body do |chunk|
        time_left(deadline)
        received += chunk.bytesize
        raise(FetchError, :too_large) if received > MAX_BYTES

        inflater ? inflater.inflate(chunk, &append) : append.call(chunk)
      end
      body
    ensure
      inflater&.close
    end

    # UTF-8 text, from the charset the site announces (UTF-8 when it says nothing or something unknown).
    def encode(body, charset)
      text = body.dup.force_encoding(announced_encoding(charset))
      text.encode(Encoding::UTF_8, invalid: :replace, undef: :replace)
    rescue EncodingError
      body.dup.force_encoding(Encoding::UTF_8).scrub
    end

    # A dummy encoding (UTF-7) cannot be converted: it is read as UTF-8, as an unknown one.
    def announced_encoding(charset)
      encoding = Encoding.find(charset.to_s)
      encoding.dummy? ? Encoding::UTF_8 : encoding
    rescue ArgumentError
      Encoding::UTF_8
    end

    # The seconds left for the whole reading; none left is a failure, not a timeout of zero (which would be none).
    def time_left(deadline)
      left = deadline - Process.clock_gettime(Process::CLOCK_MONOTONIC)
      raise(FetchError, :unreachable) unless left.positive?

      left
    end
  end
end
