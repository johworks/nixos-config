"""Verify the actual NixOS CA bundles used by the workstation and NUC."""

from pathlib import Path
import re
import ssl
import subprocess
import sys
import tempfile

BLOCKED = {
    "AAA Certificate Services",
    "Comodo AAA Services root",
    "emSign ECC Root CA - G3",
    "emSign Root CA - C1",
    "emSign ECC Root CA - C3",
}
CERTIFICATE = re.compile(rb"-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----", re.S)

with tempfile.TemporaryDirectory() as directory:
    certificate_file = Path(directory) / "root.pem"
    for bundle in sys.argv[1:]:
        context = ssl.create_default_context(cafile=bundle)
        names = {value for cert in context.get_ca_certs() for pair in cert["subject"]
                 for key, value in pair if key == "commonName"}
        assert "ISRG Root X1" in names, f"ordinary trusted roots are missing from {bundle}"

        # A root may remain present with explicit OpenSSL reject metadata.
        pkcs7 = subprocess.check_output(["openssl", "crl2pkcs7", "-nocrl", "-certfile", bundle])
        pem = subprocess.check_output(["openssl", "pkcs7", "-print_certs"], input=pkcs7)
        for certificate in CERTIFICATE.findall(pem):
            certificate_file.write_bytes(certificate + b"\n")
            name = ssl._ssl._test_decode_cert(str(certificate_file))["subject"]
            common_names = {value for pair in name for key, value in pair if key == "commonName"}
            if common_names & BLOCKED:
                result = subprocess.run(
                    ["openssl", "verify", "-purpose", "sslserver", "-no-CApath", "-no-CAstore",
                     "-CAfile", bundle, str(certificate_file)],
                    capture_output=True, text=True,
                )
                assert result.returncode != 0 and "certificate rejected" in result.stderr, (
                    f"{bundle} failed to explicitly reject {common_names}: {result.stderr}"
                )
