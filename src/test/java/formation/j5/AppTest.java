package formation.j5;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.assertEquals;

class AppTest {
    @Test
    void afficheLeMessageDeFormation() throws Exception {
        var server = App.start(0);
        try (var client = HttpClient.newHttpClient()) {
            var local = URI.create("http://127.0.0.1:" + server.getAddress().getPort() + "/");
            var request = HttpRequest.newBuilder(local).GET().build();
            var response = client.send(request, HttpResponse.BodyHandlers.ofString());
            assertEquals(200, response.statusCode());
            assertEquals("Bonjour DevOps J5\n", response.body());
        } finally {
            server.stop(0);
        }
    }
}
