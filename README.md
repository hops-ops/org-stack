# org-stack

Crossplane configuration for unified Organization, Team, and User identity across AWS Identity Center, Zitadel, and GitHub.

## APIs

| Kind | Plural | Role |
|---|---|---|
| `Organization` | `organizations.hops.ops.com.ai` | Binding point for an existing AWS Identity Center instance, Zitadel org/project, and GitHub org. Creates no external infrastructure. |
| `Team` | `teams.hops.ops.com.ai` | Nested team that composes an Identity Store group and account assignments, a GitHub team and repository grants, and a Zitadel project role. |
| `User` | `users.hops.ops.com.ai` | One human. Creates matching AWS Identity Store and Zitadel accounts, GitHub org/team access, and team grants. |

## v1 sign-in design

AWS Identity Store users are created directly and matched by email to Zitadel users. Zitadel cannot push SCIM to AWS without a separate bridge, so this package does not configure Zitadel-to-AWS SAML/SCIM federation.

## Offboarding

- `spec.enabled: false` keeps the AWS Identity Store user and Zitadel HumanUser, and removes AWS group memberships, GitHub org/team access, and Zitadel project grants.
- Deleting the `User` XR deletes the managed accounts and memberships.

GitHub users already exist independently of this package. Soft offboarding therefore removes GitHub `Membership` and `TeamMembership` rather than a GitHub user account.

## Prerequisites

- Crossplane v2 with namespaced managed resources
- `provider-aws-identitystore`, `provider-aws-ssoadmin`, `provider-upjet-zitadel`, and `provider-upjet-github`
- Existing Identity Center instance, Zitadel organization/project, and GitHub organization plus ProviderConfigs

## Usage

```yaml
apiVersion: hops.ops.com.ai/v1alpha1
kind: Organization
metadata:
  name: hops
  namespace: default
spec:
  aws:
    region: us-east-2
    identityStoreId: d-1234567890
    instanceArn: arn:aws:sso:::instance/ssoins-1234567890abcdef
    providerConfigRef:
      name: aws-identity
  zitadel:
    orgId: "373268222482392664"
    projectId: "373410628280264299"
    providerConfigRef:
      name: zitadel
  github:
    orgName: hops-ops
    providerConfigRef:
      name: github
```

See `examples/` for Team nesting and User lifecycle manifests.

## Development

```sh
make render
make validate
make test
```

## License

Apache-2.0
