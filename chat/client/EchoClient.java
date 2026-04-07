// Java Client
import java.io.*;
import java.net.*;

class EchoClient {
  public static void main(String[] args) {
    try {
      run(args);
    } catch (Exception e) {
      System.err.println("Error: " + e.getMessage());
      System.exit(1);
    }
  }

  private static void run(String[] args) throws IOException, InterruptedException {
    final String DEFAULT_HOST = "localhost";
    final int DEFAULT_PORT = 6666;

    String host = args.length > 0 && args[0] != null ? args[0] : DEFAULT_HOST;
    int port = args.length > 1 && args[1] != null ? Integer.parseInt(args[1]) : DEFAULT_PORT;
    Socket s = null;
    try {
      s = new Socket(host, port);
    } catch (java.net.ConnectException ce) {
      throw new IOException("Could not connect to " + host + ":" + port + " - " + ce.getMessage());
    }

    try (
      BufferedReader in = new BufferedReader(new InputStreamReader(s.getInputStream()));
      PrintWriter out = new PrintWriter(new OutputStreamWriter(s.getOutputStream()), true);
      BufferedReader stdin = new BufferedReader(new InputStreamReader(System.in));
    ) {
      // Reader thread: prints any incoming messages from server
      Thread reader = new Thread(() -> {
        try {
          String srvLine;
          while ((srvLine = in.readLine()) != null) {
            System.out.println(srvLine);
            System.out.print("> "); // re-print prompt
          }
        } catch (IOException e) {
          // socket closed or read error
        }
      });
      reader.setDaemon(true);
      reader.start();

      String line;
      while (true) {
        System.out.print("> ");
        if ((line = stdin.readLine()) == null) {
          // EOF from user; close socket and exit
          s.close();
          break;
        }
        out.println(line);
        // Exit after sending empty string
        if (line.trim().isEmpty()) {
          System.out.println("Sent empty command, terminating connection...");
          s.close();
          break;
        }
      }

      // wait a short moment for background reader to finish printing
      reader.join(100);
    } finally {
      if (s != null && !s.isClosed()) {
        try { s.close(); } catch (IOException _e) { }
      }
    }
  }
}
