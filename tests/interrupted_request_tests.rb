class SimulatedInterrupt < Exception; end

class InterruptResponse < Excon::Middleware::Base
  def response_call(_datum)
    raise SimulatedInterrupt
  end
end

Shindo.tests('Excon interrupted requests') do
  interrupting_middlewares = [InterruptResponse] + Excon.defaults[:middlewares]

  with_rackup('basic.ru') do
    tests('persistent connection does not reuse an interrupted socket').returns('bar') do
      connection = Excon.new('http://127.0.0.1:9292', :persistent => true)
      begin
        connection.request(:path => '/foo', :middlewares => interrupting_middlewares)
      rescue SimulatedInterrupt
      end
      connection.request(:path => '/bar').body
    end

    tests('non-persistent connection does not reuse an interrupted socket').returns('bar') do
      connection = Excon.new('http://127.0.0.1:9292', :persistent => false)
      begin
        connection.request(:path => '/foo', :middlewares => interrupting_middlewares)
      rescue SimulatedInterrupt
      end
      connection.request(:path => '/bar').body
    end

    tests('a request from another thread does not clear an interrupted socket').returns('bar') do
      connection = Excon.new('http://127.0.0.1:9292', :persistent => true)
      begin
        connection.request(:path => '/foo', :middlewares => interrupting_middlewares)
      rescue SimulatedInterrupt
      end
      Thread.new { connection.request(:path => '/foo') }.join
      connection.request(:path => '/bar').body
    end

    tests('pipelined requests do not reuse an interrupted socket').returns('bar') do
      connection = Excon.new('http://127.0.0.1:9292', :persistent => true)
      begin
        connection.requests([{ :path => '/foo', :middlewares => interrupting_middlewares }])
      rescue SimulatedInterrupt
      end
      connection.request(:path => '/bar').body
    end
  end
end
