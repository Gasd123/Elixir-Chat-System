defmodule Chat.ProxyServer do
  use GenServer
  require Logger

  @port 6666

  def start_link(_) do
    GenServer.start_link(__MODULE__, %{}, name: __MODULE__)
  end

  @impl true
  def init(state) do
    {:ok, listen_socket} =
      :gen_tcp.listen(@port, [:binary, active: false, packet: :line, reuseaddr: true])

    Logger.info("Proxy server listening on port #{@port}")
    spawn(fn -> accept_loop(listen_socket) end)
    {:ok, state}
  end

  defp accept_loop(listen_socket) do
    {:ok, socket} = :gen_tcp.accept(listen_socket)
    Logger.info("New connection accepted")

    # Spawn a handler process for this client
    spawn(fn -> Chat.Proxy.start(socket) end)

    accept_loop(listen_socket)
  end
end
