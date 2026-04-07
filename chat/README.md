# Elixir Chat System

A real-time chat application built with Elixir, enabling users to register, create groups, and exchange messages seamlessly.

## Valid Commands
- /NCK ~nickname~
  - Takes in one argument
  - Sets your nickname, making you a "registered user" (e.g. "/NCK homer" lets your username be homer). You cannot message another nickname without creating a nickname first. 
  - You can replace your nickname by running the command again with a different nickname. The previous nickname will then be available to other users.
  - Restrictions in creating a nickname
    - The nickname must not be already taken.
    - The nickname must start with a letter (A-Z).
    - The username must be less than 10 characters.
- /LST
  - Takes in no other argument
  - Shows a list of all the users that have created a nickname during your session. This command can be done without being a registered user.
- /MSG ~recipients~ ~message~
  - Takes in 2 arguments
  - Allows a registered user to message another registered user (e.g. "/MSG homer hello world" sends the message "hello world" to homer). Multiple people can receive the same message if the recipients argument is separated by commas (e.g. "/MSG homer,lisa,bart hello!" sends hello! to homer, lisa, and bart).
  - The message will be received by the recipient(s) in their terminal in the format "sender: message"
  - A message can be sent to an existing group if the recipients argument is replaced by the groupname.
  - Restrictions
    - If the sender does not have a nickname, they will be prevented from messaging another user.
    - If sending to multiple recipients, the recipients must be separated by commas with no spaces.
    - If any recipient does not exist, no message will be sent, and an error message will tell you which recipient does not exist.
    - If a message is sent to a group, the group name must be valid and findable.
- /GRP ~groupname~ ~users~
  - Takes in 2 arguments
  - Assigns a group name to a list of one or more users (e.g. "/GRP #simpsons homer,bart,lisa" allows you to group three users together to message easier). You can then message every user in the group by using the /MSG command, followed by the groupname beginning with a '#' symbol.
  - Restrictions
    - The group name must start with a '#' symbol.
    - The group name must be less than 11 characters long, including the '#' symbol.
    - If making a group with more than one person, the users argument must have valid nicknames be separated by commas with no spaces.

###### (Words contained in tildes are arguments for the command)

# How to run the program
## Run Proxy Server
1. `cd chat`
2. `iex -S mix`

## Set up the users
1. On a separate terminal, `cd chat/client`
2. Choose either the Java or Elixir client

### Java Client
3. `javac EchoClient.java` if the client hasn't been compiled yet
4. `java EchoClient.java`
5. Press "CTRL + C" to exit the application

### Elixir Client
3. `iex client.ex`
4. `Chat.Client.start`
5. Press "CTRL + C" to exit the application

## Enjoy!
6. Use the client terminal to talk with multiple terminals.
