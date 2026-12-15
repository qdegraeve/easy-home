require "rails_helper"
require "openssl"
require "socket"

# The connection goes to the address that was verified, while the TLS handshake and the check of the certificate keep
# using the name of the address (docs/conception/cuisine.md, § 7). Proven against a real TLS server on the loopback of
# the machine, standing for a public site: the name does not resolve there, only the resolver given to the fetcher
# says where it is. Nothing leaves the machine.
RSpec.describe RecipeImport::Fetcher, "pinned to the verified address" do
  let(:host) { "recettes.example.test" }
  # The loopback of the machine is not a public address: the guard is told it is, for this local server only.
  let(:anything_goes) { double("guard", public?: true) }
  let(:html) { "<html><body>Servi par le serveur local</body></html>" }

  def certificate_for(name)
    key = OpenSSL::PKey::RSA.new(2048)
    certificate = OpenSSL::X509::Certificate.new
    certificate.version = 2
    certificate.serial = 1
    certificate.subject = OpenSSL::X509::Name.parse("/CN=#{name}")
    certificate.issuer = certificate.subject
    certificate.public_key = key.public_key
    certificate.not_before = 1.day.ago
    certificate.not_after = 1.day.from_now
    extensions = OpenSSL::X509::ExtensionFactory.new(certificate, certificate)
    certificate.add_extension(extensions.create_extension("subjectAltName", "DNS:#{name}"))
    certificate.add_extension(extensions.create_extension("basicConstraints", "CA:TRUE", true))
    certificate.sign(key, OpenSSL::Digest.new("SHA256"))
    [ certificate, key ]
  end

  # One request answered by a TLS server on 127.0.0.1; returns what the server saw.
  def serve_once(certificate, key)
    tcp = TCPServer.new("127.0.0.1", 0)
    context = OpenSSL::SSL::SSLContext.new
    context.cert = certificate
    context.key = key
    seen = { servername: nil, request: nil }
    context.servername_cb = proc do |(_socket, name)|
      seen[:servername] = name
      nil
    end
    thread = Thread.new do
      client = OpenSSL::SSL::SSLSocket.new(tcp.accept, context)
      client.accept
      seen[:request] = client.readpartial(4096)
      client.write("HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nContent-Length: #{html.bytesize}\r\n\r\n#{html}")
      client.close
    rescue OpenSSL::SSL::SSLError, IOError, SystemCallError
      # The client refused the certificate: nothing to answer.
      seen[:refused] = true
    end
    yield(tcp.addr[1], seen)
  ensure
    thread&.join(5)
    thread&.kill
    tcp&.close
  end

  def fetcher_for(certificate, port)
    store = OpenSSL::X509::Store.new
    store.add_cert(certificate)
    described_class.new(
      resolver: ->(_name) { [ "127.0.0.1" ] },
      guard: anything_goes,
      ports: [ port ],
      cert_store: store
    )
  end

  around do |example|
    WebMock.disable_net_connect!(allow_localhost: true, allow: ->(uri) { uri.host == host })
    example.run
  ensure
    WebMock.disable_net_connect!(allow_localhost: true)
  end

  it "connects to the verified IP and uses the name for the SNI, the Host header and the certificate" do
    certificate, key = certificate_for(host)

    serve_once(certificate, key) do |port, seen|
      page = fetcher_for(certificate, port).fetch("https://#{host}:#{port}/rougail")

      expect(page.body).to eq(html)
      expect(seen[:servername]).to eq(host)
      expect(seen[:request]).to start_with("GET /rougail HTTP/1.1\r\n")
      expect(seen[:request]).to include("Host: #{host}:#{port}\r\n")
    end
  end

  # A server that sends its headers one byte at a time, never stopping on its own: read_timeout alone (per read) would
  # wait for it as long as it drips.
  it "gives up on a server that drips its headers, once the whole time is spent" do
    tcp = TCPServer.new("127.0.0.1", 0)
    dripped = 0
    thread = Thread.new do
      client = tcp.accept
      client.readpartial(4096)
      "HTTP/1.1 200 OK\r\nX-Slow: #{'a' * 1_000}".each_char do |character|
        client.write(character)
        dripped += 1
        IO.select(nil, nil, nil, 0.02)
      end
    rescue IOError, SystemCallError
      # The client gave up and closed.
    end
    port = tcp.addr[1]
    dripping = described_class.new(
      resolver: ->(_name) { [ "127.0.0.1" ] },
      guard: anything_goes,
      ports: [ port ],
      total_timeout: 0.3
    )

    expect { dripping.fetch("http://#{host}:#{port}/rougail") }
      .to raise_error(RecipeImport::FetchError) { |error| expect(error.code).to eq(:unreachable) }
    expect(dripped).to be < 100
  ensure
    thread&.kill
    tcp&.close
  end

  it "refuses a server whose certificate is not the one of the name, even if it is the verified address" do
    certificate, key = certificate_for("another-name.example.test")

    serve_once(certificate, key) do |port, seen|
      expect { fetcher_for(certificate, port).fetch("https://#{host}:#{port}/rougail") }
        .to raise_error(RecipeImport::FetchError) { |error| expect(error.code).to eq(:unreachable) }
      expect(seen[:request]).to be_nil
    end
  end

  it "refuses a server whose certificate is not trusted" do
    certificate, key = certificate_for(host)

    serve_once(certificate, key) do |port, _seen|
      untrusted = described_class.new(
        resolver: ->(_name) { [ "127.0.0.1" ] },
        guard: anything_goes,
        ports: [ port ],
        cert_store: OpenSSL::X509::Store.new
      )

      expect { untrusted.fetch("https://#{host}:#{port}/rougail") }
        .to raise_error(RecipeImport::FetchError) { |error| expect(error.code).to eq(:unreachable) }
    end
  end
end
