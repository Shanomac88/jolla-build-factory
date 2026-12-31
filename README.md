# Jolla Build Factory

I built this workflow to generate, build and verify native Sailfish OS RPMs for ARM64. Its first template is a small information app. The factory records the app metadata and source snapshot so a build result can be checked against the exact project revision submitted.

```mermaid
flowchart LR
    A[App template] --> B[Source snapshot]
    B --> C[Build queue]
    C --> D[Sailfish SDK worker]
    D --> E[RPM verification]
    E --> F[Package download]
```

## Build and verification

1. Define the app name, package identifier, version and content, then archive the generated source.
2. Queue the source snapshot for the Sailfish SDK build worker. Builds run one at a time.
3. Compare the returned RPM with the build request and source revision. Verify its package metadata and checksum before offering it for download.

The prototype has an ARM64 demo RPM. Automated tests use temporary workspaces and simulated SDK and SSH results to check the workflow. Device installation and deployment require separate validation.

## Related work

[HomeControl Pro](https://github.com/Shanomac88/homecontrol-pro) showcases the Sailfish OS client. [Portfolio](https://github.com/Shanomac88)
