# Elixir Client
defmodule Chat.Client do
  @host ~c'localhost'
	@port 6666

	def start do
		case :gen_tcp.connect(@host, @port, [:binary, active: false, packet: :line]) do
			{:ok, socket} ->
				IO.puts("Connected to chat server on #{@host}:#{@port}")
				spawn(fn -> listen(socket) end)
				input_loop(socket)
			{:error, reason} ->
				IO.puts("Failed to connect: #{inspect(reason)}")
		end
	end

	defp input_loop(socket) do
		case IO.gets("") do
			:eof ->
				:gen_tcp.close(socket)
				IO.puts("Disconnected.")
			input ->
				:gen_tcp.send(socket, String.trim(input) <> "\n")
				input_loop(socket)
		end
	end

	defp listen(socket) do
		case :gen_tcp.recv(socket, 0) do
			{:ok, data} ->
				IO.puts(String.trim(data))
				listen(socket)
			{:error, :closed} ->
				IO.puts("Server closed connection.")
			{:error, reason} ->
				IO.puts("Error: #{inspect(reason)}")
		end
	end
end

# To run: Chat.Client.start()
