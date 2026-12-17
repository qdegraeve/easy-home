require "rails_helper"

RSpec.describe RecipeImport::Fetcher do
  let(:public_ip) { "93.184.216.34" }
  let(:addresses) { { "recettes.example.com" => [ public_ip ] } }
  # An IP written as the host is its own address, as with the real look-up.
  let(:resolver) do
    lambda do |host|
      next addresses.fetch(host) if addresses.key?(host)
      next [ host ] if host.match?(/\A[\d.]+\z|:/)

      raise(SocketError, "unknown host")
    end
  end
  let(:fetcher) { described_class.new(resolver:) }
  let(:url) { "https://recettes.example.com/rougail" }
  let(:html) { "<html><body>Rougail</body></html>" }

  def html_response(body = html, headers = {})
    { status: 200, body:, headers: { "Content-Type" => "text/html; charset=utf-8" }.merge(headers) }
  end

  def failure_code(address = url)
    fetcher.fetch(address)
    nil
  rescue RecipeImport::FetchError => error
    error.code
  end

  def gzip(text)
    output = StringIO.new
    Zlib::GzipWriter.wrap(output) { |writer| writer.write(text) }
    output.string
  end

  describe "a page" do
    it "returns the address read and the page as UTF-8 text" do
      stub_request(:get, url).to_return(html_response("<p>Crème brûlée</p>"))

      page = fetcher.fetch("#{url}#instructions")

      expect(page.url).to eq(url)
      expect(page.body).to eq("<p>Crème brûlée</p>")
      expect(page.body.encoding).to eq(Encoding::UTF_8)
    end

    it "reads http as well, and the query string" do
      stub_request(:get, "http://recettes.example.com/r?id=3").to_return(html_response)

      expect(fetcher.fetch("http://recettes.example.com/r?id=3").body).to eq(html)
    end

    it "sends no cookie and a plain request: html, gzip or identity, an agent that says what it is" do
      stub = stub_request(:get, url).to_return(html_response(html, "Set-Cookie" => "session=abc; Path=/"))

      fetcher.fetch(url)

      expect(
        a_request(:get, url).with do |request|
          request.headers["Accept"] == "text/html" &&
            request.headers["Accept-Encoding"] == "gzip, identity" &&
            request.headers["User-Agent"] == "EasyHome recipe import" &&
            !request.headers.key?("Cookie") && !request.headers.key?("Authorization")
        end
      ).to have_been_made.once
      expect(stub).to have_been_requested
    end

    it "decodes the charset the site announces" do
      stub_request(:get, url).to_return(
        status: 200,
        body: "Cr\xE8me".b,
        headers: { "Content-Type" => "text/html; charset=ISO-8859-1" }
      )

      expect(fetcher.fetch(url).body).to eq("Crème")
    end

    it "reads a dummy charset (UTF-7) as UTF-8 instead of failing" do
      stub_request(:get, url).to_return(
        status: 200,
        body: "Crème",
        headers: { "Content-Type" => "text/html; charset=utf-7" }
      )

      expect(fetcher.fetch(url).body).to eq("Crème")
    end

    it "replaces what is not valid in the charset, and an unknown charset is read as UTF-8" do
      stub_request(:get, url).to_return(
        status: 200,
        body: "ok\xFF".b,
        headers: { "Content-Type" => "text/html; charset=nope" }
      )

      expect(fetcher.fetch(url).body).to eq("ok�")
    end

    it "resolves the name once" do
      stub_request(:get, url).to_return(html_response)
      allow(resolver).to receive(:call).and_call_original

      fetcher.fetch(url)

      expect(resolver).to have_received(:call).with("recettes.example.com").once
    end
  end

  describe "what is refused of an address" do
    [
      "ftp://recettes.example.com/r", "file:///etc/passwd", "javascript:alert(1)", "gopher://recettes.example.com/",
      "//recettes.example.com/r", "recettes.example.com/r", "", "   ", "https://", "http://:80/", "not an address",
      "https://user:secret@recettes.example.com/r", "https://user@recettes.example.com/r",
      "https://recettes.example.com:8443/r", "http://recettes.example.com:8080/r", "http://recettes.example.com:22/",
      "https://recettes.example.com:0/", "http://recettes.example.com:8/"
    ].each do |address|
      it "refuses #{address.inspect} without resolving anything" do
        allow(resolver).to receive(:call)

        expect(failure_code(address)).to eq(:invalid_url)
        expect(resolver).not_to have_received(:call)
      end
    end

    it "refuses an address that is too long" do
      expect(failure_code("https://recettes.example.com/#{'a' * 2_000}")).to eq(:invalid_url)
    end

    it "refuses nil" do
      expect(failure_code(nil)).to eq(:invalid_url)
    end

    it "accepts the usual ports, written or not" do
      stub_request(:get, "https://recettes.example.com/a").to_return(html_response)
      stub_request(:get, "http://recettes.example.com/b").to_return(html_response)

      expect(fetcher.fetch("https://recettes.example.com:443/a").body).to eq(html)
      expect(fetcher.fetch("http://recettes.example.com:80/b").body).to eq(html)
    end
  end

  describe "the network of the server" do
    let(:addresses) do
      {
        "interne.example.com" => [ "10.0.0.5" ],
        "metadata.example.com" => [ "169.254.169.254" ],
        "boucle.example.com" => [ "127.0.0.1" ],
        "boucle6.example.com" => [ "::1" ],
        "mapped.example.com" => [ "::ffff:127.0.0.1" ],
        "nat64.example.com" => [ "64:ff9b::a9fe:a9fe" ],
        "six-to-four.example.com" => [ "2002:7f00:1::" ],
        "melange.example.com" => [ public_ip, "192.168.1.10" ],
        "vide.example.com" => []
      }
    end

    %w[interne metadata boucle boucle6 mapped nat64 six-to-four melange].each do |name|
      it "refuses #{name}, and connects to nothing" do
        stub_request(:any, /.*/)

        expect(failure_code("https://#{name}.example.com/")).to eq(:refused_address)
        expect(a_request(:any, /.*/)).not_to have_been_made
      end
    end

    it "is unreachable when the name does not resolve or gives nothing" do
      expect(failure_code("https://inconnu.example.com/")).to eq(:unreachable)
      expect(failure_code("https://vide.example.com/")).to eq(:unreachable)
    end

    it "refuses an address written as an IP of the inside, with the real look-up" do
      real = described_class.new

      [ "http://127.0.0.1/", "http://[::1]/", "http://10.1.2.3/", "http://169.254.169.254/latest/meta-data/",
        "http://[::ffff:7f00:1]/", "http://0.0.0.0/", "http://192.168.0.1/" ].each do |address|
        expect { real.fetch(address) }.to raise_error(RecipeImport::FetchError) { |error|
          expect(error.code).to eq(:refused_address), address
        }
      end
    end
  end

  describe "redirections" do
    let(:addresses) do
      {
        "recettes.example.com" => [ public_ip ],
        "autre.example.com" => [ public_ip ],
        "interne.example.com" => [ "10.0.0.5" ]
      }
    end

    def redirect_to(location, status: 302)
      { status:, headers: { "Location" => location } }
    end

    it "follows a relative one and an absolute one, and returns the address finally read" do
      stub_request(:get, url).to_return(redirect_to("/nouvelle"))
      stub_request(:get, "https://recettes.example.com/nouvelle")
        .to_return(redirect_to("https://autre.example.com/fin#x"))
      stub_request(:get, "https://autre.example.com/fin").to_return(html_response)

      page = fetcher.fetch(url)

      expect(page.url).to eq("https://autre.example.com/fin")
      expect(page.body).to eq(html)
    end

    it "follows 301, 302, 303, 307 and 308" do
      [ 301, 302, 303, 307, 308 ].each do |status|
        stub_request(:get, "https://recettes.example.com/s#{status}").to_return(redirect_to("/fin", status:))
      end
      stub_request(:get, "https://recettes.example.com/fin").to_return(html_response)

      [ 301, 302, 303, 307, 308 ].each do |status|
        expect(fetcher.fetch("https://recettes.example.com/s#{status}").body).to eq(html)
      end
    end

    it "follows 3 redirections at most" do
      stub_request(:get, "https://recettes.example.com/0").to_return(redirect_to("/1"))
      stub_request(:get, "https://recettes.example.com/1").to_return(redirect_to("/2"))
      stub_request(:get, "https://recettes.example.com/2").to_return(redirect_to("/3"))
      stub_request(:get, "https://recettes.example.com/3").to_return(html_response)
      stub_request(:get, "https://recettes.example.com/4").to_return(html_response)

      expect(fetcher.fetch("https://recettes.example.com/0").body).to eq(html)

      stub_request(:get, "https://recettes.example.com/3").to_return(redirect_to("/4"))
      expect(failure_code("https://recettes.example.com/0")).to eq(:unreachable)
    end

    it "gives up on a loop" do
      stub_request(:get, url).to_return(redirect_to(url))

      expect(failure_code).to eq(:unreachable)
      expect(a_request(:get, url)).to have_been_made.times(4)
    end

    it "checks again the address of each redirection: the inside, a scheme, a port, a name that is not an address" do
      {
        "https://interne.example.com/admin" => :refused_address,
        "http://10.0.0.5/" => :refused_address,
        "http://[::1]/" => :refused_address,
        "ftp://autre.example.com/" => :invalid_url,
        "https://autre.example.com:8443/" => :invalid_url,
        "https://user:pass@autre.example.com/" => :invalid_url,
        "file:///etc/passwd" => :invalid_url,
        "http://" => :invalid_url
      }.each do |location, code|
        stub_request(:get, url).to_return(redirect_to(location))

        expect(failure_code).to eq(code), location
      end
      expect(a_request(:get, /interne|10\.0\.0\.5|autre/)).not_to have_been_made
    end

    it "is unreachable when the redirection points nowhere" do
      stub_request(:get, url).to_return(status: 302)

      expect(failure_code).to eq(:unreachable)
    end

    it "does not send a cookie along the way" do
      stub_request(:get, url).to_return(status: 302, headers: { "Location" => "/b", "Set-Cookie" => "a=b" })
      stub_request(:get, "https://recettes.example.com/b").to_return(html_response)

      fetcher.fetch(url)

      expect(a_request(:get, "https://recettes.example.com/b").with { |request| !request.headers.key?("Cookie") })
        .to have_been_made
    end
  end

  describe "the answer" do
    it "is unreachable for anything but a 200 page" do
      [ 204, 400, 401, 403, 404, 410, 429, 500, 503 ].each do |status|
        stub_request(:get, url).to_return(status:, body: html, headers: { "Content-Type" => "text/html" })

        expect(failure_code).to eq(:unreachable), status.to_s
      end
    end

    it "is not html for another type, or none" do
      [ "application/json", "text/plain", "application/pdf", "image/png", "application/xhtml+xml", "text/htmlx" ]
        .each do |type|
        stub_request(:get, url).to_return(status: 200, body: "{}", headers: { "Content-Type" => type })

        expect(failure_code).to eq(:not_html), type
      end

      stub_request(:get, url).to_return(status: 200, body: "<html></html>", headers: {})
      expect(failure_code).to eq(:not_html)
    end

    it "reads text/html whatever its case, with or without a charset" do
      stub_request(:get, url).to_return(status: 200, body: html, headers: { "Content-Type" => "TEXT/HTML" })

      expect(fetcher.fetch(url).body).to eq(html)
    end

    it "is unreachable when the connection fails, trying each address given" do
      addresses["recettes.example.com"] = [ "93.184.216.34", "2606:2800:220:1::1" ]
      stub_request(:get, url).to_raise(Errno::ECONNREFUSED)

      expect(failure_code).to eq(:unreachable)
      expect(a_request(:get, url)).to have_been_made.twice
    end

    it "is unreachable on a timeout, a reset, an unknown host, a TLS failure or a broken answer" do
      [ Net::OpenTimeout, Net::ReadTimeout, Errno::ECONNRESET, SocketError, OpenSSL::SSL::SSLError, EOFError,
        Net::HTTPBadResponse ].each do |error|
        stub_request(:get, url).to_raise(error)

        expect(failure_code).to eq(:unreachable), error.to_s
      end
    end

    it "is unreachable once ten seconds are gone, before connecting to anything" do
      offset = 0
      allow(Process).to receive(:clock_gettime).and_wrap_original do |original, *arguments|
        original.call(*arguments) + offset
      end
      slow_resolver = lambda do |_host|
        offset += 11
        [ public_ip ]
      end
      stub_request(:get, url).to_return(html_response)

      expect { described_class.new(resolver: slow_resolver).fetch(url) }
        .to raise_error(RecipeImport::FetchError) { |error| expect(error.code).to eq(:unreachable) }
      expect(a_request(:get, url)).not_to have_been_made
    end
  end

  describe "the size" do
    it "refuses a page that announces more than 2 MB, without reading it" do
      stub_request(:get, url).to_return(
        html_response("x", "Content-Length" => (described_class::MAX_BYTES + 1).to_s)
      )

      expect(failure_code).to eq(:too_large)
    end

    it "stops reading a page that is more than 2 MB without having said so" do
      stub_request(:get, url).to_return(html_response("x" * (described_class::MAX_BYTES + 1)))

      expect(failure_code).to eq(:too_large)
    end

    it "reads a page of exactly 2 MB" do
      stub_request(:get, url).to_return(html_response("x" * described_class::MAX_BYTES))

      expect(fetcher.fetch(url).body.bytesize).to eq(described_class::MAX_BYTES)
    end
  end

  describe "compression" do
    it "decodes a gzip page" do
      stub_request(:get, url).to_return(html_response(gzip("<p>Crème</p>"), "Content-Encoding" => "gzip"))

      expect(fetcher.fetch(url).body).to eq("<p>Crème</p>")
    end

    it "reads a page that is announced as not compressed" do
      stub_request(:get, url).to_return(html_response(html, "Content-Encoding" => "identity"))

      expect(fetcher.fetch(url).body).to eq(html)
    end

    it "counts the size once inflated: a small gzip that holds more than 2 MB is too large" do
      bomb = gzip("a" * (described_class::MAX_BYTES * 20))
      expect(bomb.bytesize).to be < 100_000
      stub_request(:get, url).to_return(html_response(bomb, "Content-Encoding" => "gzip"))

      expect(failure_code).to eq(:too_large)
    end

    it "counts the size sent too: a gzip that does not compress is too large past 2 MB" do
      noise = Random.bytes(described_class::MAX_BYTES + 1_000)
      stub_request(:get, url).to_return(html_response(gzip(noise), "Content-Encoding" => "gzip"))

      expect(failure_code).to eq(:too_large)
    end

    it "is unreachable for a broken gzip, or for an encoding that was not asked" do
      stub_request(:get, url).to_return(html_response("not gzip at all", "Content-Encoding" => "gzip"))
      expect(failure_code).to eq(:unreachable)

      [ "br", "deflate", "compress", "zstd" ].each do |encoding|
        stub_request(:get, url).to_return(html_response(html, "Content-Encoding" => encoding))

        expect(failure_code).to eq(:unreachable), encoding
      end
    end
  end
end
