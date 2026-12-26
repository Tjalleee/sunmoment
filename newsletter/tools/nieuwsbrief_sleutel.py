"""Makes the key pair for the newsletter list (README.md, "Set-up").

The website encrypts every sign-up with the PUBLIC key (libsodium sealed
box) before it goes to the private GitHub repository. Only the PRIVATE key
can read them again; it never goes into git, onto the web space or into a
mail.

  python3 tools/nieuwsbrief_sleutel.py ~/newsletter-key.txt

Prints the public key (for 'public_key' in the config on the server) and
writes the private key to the file you name, readable only by you. The
file must lie outside this repository; an existing file is never
overwritten.

Needs PyNaCl:  python3 -m pip install pynacl
"""
import argparse
import base64
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
# The repository this script is in: the nearest folder with a .git.
ROOT = HERE
while not os.path.exists(os.path.join(ROOT, ".git")) and os.path.dirname(ROOT) != ROOT:
    ROOT = os.path.dirname(ROOT)


def need_nacl():
    try:
        import nacl.public  # noqa: F401
    except ImportError:
        sys.exit("PyNaCl is missing. Install it with: python3 -m pip install pynacl")
    import nacl.public
    return nacl.public


def inside_repo(path):
    # Only when this script really sits in the repository (a folder
    # with a .git): a copy downloaded elsewhere must not refuse its own folder.
    root = os.path.realpath(ROOT)
    if not os.path.exists(os.path.join(root, ".git")):
        return False
    path = os.path.realpath(path)
    return path == root or path.startswith(root + os.sep)


def make_keys():
    """(public key, private key), both base64 (32 bytes each)."""
    public = need_nacl()
    sk = public.PrivateKey.generate()
    return (base64.b64encode(bytes(sk.public_key)).decode(),
            base64.b64encode(bytes(sk)).decode())


def write_private(path, private_b64):
    if inside_repo(path):
        raise SystemExit("The private key does not belong in the repository. Choose a "
                         "place outside it, for example ~/newsletter-key.txt.")
    # O_EXCL: never overwrite an existing key (that would lose every
    # sign-up encrypted with it). 0600: only you can read it.
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.write(private_b64 + "\n")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("file", help="where the private key goes (outside the repository)")
    args = ap.parse_args(argv)
    path = os.path.abspath(os.path.expanduser(args.file))
    if os.path.exists(path):
        sys.exit(f"{path} exists. An existing key is never overwritten.")
    pub, priv = make_keys()
    write_private(path, priv)
    print("Public key (for 'public_key' in config.php on the server):")
    print(pub)
    print(f"\nPrivate key written to {path}.")
    print("Keep that file safe (for example also in your password manager).")
    print("Lost = the sign-ups can no longer be read. Never in git or on the server.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
