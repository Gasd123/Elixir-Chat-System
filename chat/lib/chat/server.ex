defmodule Chat.Server do
  require Logger
  use GenServer
  @store Chat.Store

  # --- Client API ---
  def start_link(_) do
    GenServer.start_link(__MODULE__, :ok, name: {:global, __MODULE__})
  end

  # --- Server Callbacks ---
  @impl true
  def init(:ok) do
    :ets.new(@store, [:named_table, :public])
    IO.puts("Chat.Server started")
    {:ok, %{}}
  end

  # Handle /NCK command, Register a nickname
  @impl true
  def handle_call({:register_nickname, pid, nickname}, _from, state) do
    cond do
      # Unique nickname check
      :ets.lookup(@store, nickname) != [] ->
        {:reply, {:error, "The nickname has already been taken"}, state}

      # Valid first character check
      not valid_first_char?(nickname) ->
        {:reply, {:error, "Nickname has to start with a letter"}, state}

      # Valid length check
      String.length(nickname) > 10 ->
        {:reply, {:error, "Nickname has to be less than 10 characters"}, state}

      # Valid characters check
      not valid_nickname_chars?(nickname) ->
        {:reply, {:error, "Nickname can only contain letters, numbers, and underscores"}, state}

      true ->
        IO.puts("All valid!")
        # Expect socket to be passed as part of pid tuple: {pid, socket}
        actual_pid = if is_tuple(pid) and tuple_size(pid) == 2, do: elem(pid, 0), else: pid
        socket = if is_tuple(pid) and tuple_size(pid) == 2, do: elem(pid, 1), else: nil
        # Remove any previous nickname for this PID
        for {old_nick, p, _s} <- :ets.tab2list(@store), p == actual_pid do
          :ets.delete(@store, old_nick)
        end
        :ets.insert(@store, {nickname, actual_pid, socket})
        {:reply, :ok, state}
    end
  end

  # Handle /LST command, list all nicknames
  @impl true
  def handle_call(:list_users, _from, state) do
  nicknames = for {nickname, _pid, _socket} <- :ets.tab2list(@store), do: nickname
  {:reply, nicknames, state}
  end

  # Handle /MSG command, messages the recipients.
  @impl true
  def handle_call({:message_users, recipients, message}, from, state) do
    sender_pid = elem(from, 0)
    sender_nick = get_nickname_by_pid(sender_pid)

    cond do
      # Check if the sender has a nickname
      sender_nick == nil ->
        {:reply, {:error, "Cannot send a message without a valid nickname"}, state}

      # Check all recipients exist
      (missing = Enum.filter(recipients, fn rec -> :ets.lookup(@store, rec) == [] end)) != [] ->
        {:reply, {:error, "Recipient(s) not found: #{Enum.join(missing, ", ")}"}, state}

      true ->
        # Send the message to all recipients
        for rec <- recipients do
          case :ets.lookup(@store, rec) do
            [{^rec, _rec_pid, socket}] when not is_nil(socket) ->
              :gen_tcp.send(socket, "#{sender_nick}: #{message}\r\n")
          end
        end
        {:reply, :ok, state}
    end
  end

  # Helper Functions

  # Valid first letter
  def valid_first_char?(nickname) do
    case String.at(nickname, 0) do
      <<char>> when char in ?a..?z or char in ?A..?Z -> true
      _ -> false
    end
  end

  # Valid username with only alphanumerical and _ characters allowed
  def valid_nickname_chars?(nickname) do
    String.match?(nickname, ~r/^\w+$/)
  end


  # Get the nickname of the sender
  def get_nickname_by_pid(pid) do
    case Enum.find(:ets.tab2list(@store), fn {_nickname, p, _socket} -> p == pid end) do
      {nickname, ^pid, _socket} -> nickname
      _ -> nil
    end
  end
end
