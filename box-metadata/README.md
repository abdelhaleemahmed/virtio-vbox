# Box Metadata Files

Vagrant box catalog metadata files that enable `vagrant box outdated` and `vagrant box update` for locally hosted boxes.

## What These Files Are

Each JSON file is a Vagrant box catalog. Vagrant uses it to track which version of a box is installed and whether a newer version is available. Without a catalog, Vagrant has no way to check for updates on boxes added from local `.box` files.

## How to Use

### Adding a box with its catalog

```bash
vagrant box add custom/rockylinux-9 box-metadata/rockylinux-9.json
```

Vagrant reads the catalog, downloads the `.box` file from the `url` field, and registers it under the name `custom/rockylinux-9` at version `1.0.0`.

### Using in a Vagrantfile

```ruby
Vagrant.configure("2") do |config|
  config.vm.box = "custom/rockylinux-9"
end
```

### Checking for updates

```bash
vagrant box outdated
```

Vagrant compares the installed version against the catalog and reports if a newer version entry exists.

### Updating to a newer version

```bash
vagrant box update
```

## How to Update the Checksum After Building

After a Packer build produces a `.box` file, generate the SHA-256 checksum and replace the placeholder:

```bash
# Linux / Git Bash
sha256sum /path/to/boxes/rockylinux-9.7-x86_64.virtualbox.box

# PowerShell
Get-FileHash C:\path\to\boxes\rockylinux-9.7-x86_64.virtualbox.box -Algorithm SHA256
```

Copy the hash value and replace `PLACEHOLDER_UPDATE_AFTER_BUILD` in the corresponding JSON file.

## How to Add a New Version Entry

When you build an updated box (e.g., Rocky Linux 9.8), add a new object to the `versions` array:

```json
{
  "version": "1.1.0",
  "status": "active",
  "description_html": "<p>Rocky Linux 9.8, updated packages</p>",
  "description_markdown": "Rocky Linux 9.8, updated packages",
  "providers": [
    {
      "name": "virtualbox",
      "url": "file:////path/to/boxes/rockylinux-9.8-x86_64.virtualbox.box",
      "checksum_type": "sha256",
      "checksum": "abc123..."
    }
  ]
}
```

Keep older version entries in the array so users can pin to a specific version if needed.

## Creating a Catalog for a New Box

1. Copy `template.json` to a new file (e.g., `ubuntu-2404.json`).
2. Replace `BOXNAME` with the box name (e.g., `ubuntu-2404`).
3. Replace `DESCRIPTION` with a one-line description.
4. Update the `url` to point to the `.box` file location.
5. Build the box, compute the checksum, and replace the placeholder.
