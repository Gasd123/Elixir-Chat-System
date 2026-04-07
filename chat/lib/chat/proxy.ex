defmodule Chat.Proxy do
  require Logger

  def start(socket) do
    loop(socket)
  end

  defp loop(socket) do
    case :gen_tcp.recv(socket, 0) do
      {:ok, data} ->
        # Parses the command
        line = String.trim(data)
        parts = String.split(line, " ", parts: 2)
        cmd = List.first(parts)
        args = if length(parts) > 1, do: List.last(parts), else: ""
        Logger.info("cmd = #{cmd}")
        Logger.info("args = #{args}")
        # For case insensitivity
        cmd = String.upcase(cmd)

        cond do
          cmd == "/NCK" ->
            # Handle nickname registration
            nickname = String.trim(args)
            Logger.info("Calling GenServer: #{inspect({:global, Chat.Server})}")
            result = GenServer.call({:global, Chat.Server}, {:register_nickname, {self(), socket}, nickname})
            Logger.info("[Proxy] Registration result: #{inspect(result)}")
            :gen_tcp.send(socket, "#{inspect(result)}\r\n")

          cmd == "/LST" ->
            # Handle list nicknames
            Logger.info("[Proxy] Listing nicknames")
            nicknames = GenServer.call({:global, Chat.Server}, :list_users)
            Logger.info("[Proxy] Nicknames returned: #{inspect(nicknames)}")
            response = Enum.join(nicknames, ", ") <> "\r\n"
            :gen_tcp.send(socket, response)

          cmd == "/MSG" ->
            # Handle sending messages
            msg_args = String.split(args, " ", parts: 2)
            if length(msg_args) < 2 do
              :gen_tcp.send(socket, "ERROR: /MSG requires recipients and a message\r\n")
            else
              [recipients, message] = msg_args
              recipients_list =
                if String.starts_with?(recipients, "#") do
                  # If the recipients variable is a group
                  case :ets.lookup(:groups, recipients) do
                    [{^recipients, users}] ->
                      Logger.info("[Proxy] Group recipients: #{inspect(users)}")
                      users
                    [] ->
                      Logger.info("[Proxy] Group not found: #{recipients}")
                      :gen_tcp.send(socket, "ERROR: Group not found\r\n")
                      []
                  end
                else
                  # If the recipients variable is a list of nicknames
                  String.split(recipients, ",")
                end

              if recipients_list != [] do
                result = GenServer.call({:global, Chat.Server}, {:message_users, recipients_list, message})
                :gen_tcp.send(socket, "#{inspect(result)}\r\n")
              end
            end

          cmd == "/GRP" ->
            # Handle group creation
            grp_args = String.split(args, " ", parts: 2)

            # If else statement for when the
            if length(grp_args) < 2 do
              :gen_tcp.send(socket, "ERROR: /GRP requires a group name and a list of users\r\n")
            else
              [groupname, users_str] = grp_args
              # Must be less than 11 characters and not begin with anything other than a #
              Logger.info("[Proxy] Groupname: #{groupname}, Users: #{users_str}")
              case {String.at(groupname, 0) == "#", String.length(groupname) <= 11} do
                {false, _} ->
                  # Must be less than 11 characters
                  :gen_tcp.send(socket, "ERROR: Group names must start with a '#'\r\n")
                {_, false} ->
                  # Must not begin with anything other than a #
                  :gen_tcp.send(socket, "ERROR: Group names must be less than 11 characters, including the beginning '#' character\r\n")
                {true, true} ->
                  # All recipients must exist
                  users = String.split(users_str, ",")
                  Logger.info("[Proxy] Group users: #{inspect(users)}")
                  missing_users = Enum.filter(users, fn user -> :ets.lookup(Chat.Store, user) == [] end)
                  if missing_users != [] do
                    Logger.info("[Proxy] Missing users for group: #{inspect(missing_users)}")
                    :gen_tcp.send(socket, "ERROR: The following users do not exist: #{Enum.join(missing_users, ", ")}\r\n")
                  else
                    # Insert group into the :groups table (not Chat.Store)
                    :ets.insert_new(:groups, {groupname, users})
                    Logger.info("[Proxy] Group #{groupname} created with users: #{Enum.join(users, ", ")}")
                    :gen_tcp.send(socket, "Group #{groupname} created with users: #{Enum.join(users, ", ")}\r\n")
                  end
              end
            end

          true ->
            # Handle invalid command
            Logger.info("[Proxy] Invalid command: #{cmd}")
            :gen_tcp.send(socket, "ERROR: Invalid command\r\n")
        end
  Logger.info("Received: #{String.trim(data)}")
  loop(socket)
      {:error, :closed} ->
        Logger.info("Client disconnected")
        :ok
    end
  end
end
