# Probes: security checks on your own change

Use when: the change touches authentication, permissions, tenancy, input handling, file handling, outbound requests or secrets.

Scope: verification of this change, on a local or explicitly granted test instance of the user's own system. Nothing here is aimed at a system the user does not own, and nothing is run against production. If the only reachable instance is shared or production, these checks are `blocked` and the report says so.

## Authorization: the highest-yield check

Broken access control is the first category in the OWASP Top 10, and the standard test needs more than one identity. A single admin test account sees everything, so nothing ever looks broken.

Create two test identities in different tenants or roles (`test-data-and-identities.md`), then on base and head:

| Probe | Expect |
| --- | --- |
| As user A, perform the changed action on an object that belongs to user B (swap the ID in the path, the query and the body) | Refused, and nothing changed on B's object |
| As a low-privilege user, call the changed privileged endpoint directly | Refused |
| The same request with no credentials, and with an expired or malformed one | Refused, with no detail leaked |
| A list or search endpoint the change touches, as user A | Only A's records, including in counts and pagination totals |
| Extra fields in the body that the user should not set (role, owner, tenant) | Ignored or rejected |

Check the refusal by its effect: read the object afterwards as its owner. A 403 that still performed the write is a failure.

A base-versus-head difference here matters in both directions: a check that refused on base and allows on head is a P0 regression; a check that newly refuses may break a legitimate caller.

## Input handling

For new code that puts input into a query, a command, a template, a path, a URL or HTML:

- Send a small set of standard probe values for that sink, to your own test instance only, and look for an error, a reflection or an evaluation. One or two values per sink is enough to show the handling exists.
- Send the boundary and malformed forms: empty, very long, wrong type, wrong encoding.
- For file handling: a wrong type, an oversized file, a name with path segments.
- For code that fetches a user-supplied URL: an internal address, and confirm it is refused. Use loopback targets you started.

Any probe you write that listens on a port binds to loopback only. Any probe that connects goes to an instance you started or were granted.

## Secrets

- Run the repository's secret scanner on the diff if it has one configured.
- Exercise the changed path and read the logs and error responses it produces: no tokens, passwords, connection strings or personal data in them.
- A new variable must not be echoed by a script or a CI step.

## Rate and resource limits

Where the change adds an expensive or authentication-related endpoint, check that the repository's existing limiter covers it: a handful of rapid requests on the local instance, not a flood.

## Tools

Use the static and dynamic scanners the repository already configures, against the local or granted instance. Do not install or point a scanner at anything else. Scanner output is a lead: confirm each item by a probe before reporting it.

## Reporting

- A confirmed authorization or injection failure is P0. Lead with the action needed, give the two-identity reproduction with test identities, and keep any credential out of it.
- Explain a security finding in a few more sentences than usual: a one-liner gets misread.
- A check that could not be run safely is listed under not covered, with what would be needed to run it.
