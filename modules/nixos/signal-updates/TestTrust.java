import java.security.KeyStore;
import java.util.Arrays;
import java.util.Set;
import java.util.stream.Collectors;
import javax.net.ssl.TrustManagerFactory;
import javax.net.ssl.X509TrustManager;

class TestTrust {
    public static void main(String[] args) throws Exception {
        var factory = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm());
        factory.init((KeyStore) null);
        var manager = (X509TrustManager) Arrays.stream(factory.getTrustManagers())
            .filter(m -> m instanceof X509TrustManager).findFirst().orElseThrow();
        var issuers = Set.of(manager.getAcceptedIssuers());
        var subjects = issuers.stream().map(c -> c.getSubjectX500Principal().getName())
            .collect(Collectors.joining("\n"));
        if (issuers.size() < 100 || !subjects.contains("CN=ISRG Root X1")) {
            throw new AssertionError("Ordinary trusted roots are missing from Java's default store");
        }
        for (String name : new String[]{"AAA Certificate Services", "emSign ECC Root CA - G3",
                                       "emSign Root CA - C1", "emSign ECC Root CA - C3"}) {
            if (subjects.contains("CN=" + name)) {
                throw new AssertionError("Distrusted CA remains accepted: " + name);
            }
        }
        System.out.println("Java default trust contains " + issuers.size() + " CA certificates.");
    }
}
