# Fedora's rules for images with one more: what comes from Hale's registry must carry Hale's signature.
# bootc wants a rule for everything unknown that is not "accept", so every other source is named here.
[{type: "insecureAcceptAnything"}] as $any
| .default = [{type: "reject"}]
| reduce ("docker", "atomic", "containers-storage", "dir", "docker-archive", "docker-daemon", "oci", "oci-archive", "tarball") as $from
    (.; .transports[$from][""] = $any)
| .transports.docker["ghcr.io/hale-linux"] = [{
    type: "sigstoreSigned",
    keyPath: "/usr/share/pki/containers/hale.pub",
    signedIdentity: {type: "matchRepository"}
}]
