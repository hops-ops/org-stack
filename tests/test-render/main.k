import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1

_org_xr = {
    apiVersion = "hops.ops.com.ai/v1alpha1"
    kind = "Organization"
    metadata = {name = "hops", namespace = "default"}
    spec = {
        displayName = "Hops"
        aws = {
            enabled = True
            region = "us-east-2"
            identityStoreId = "d-1234567890"
            instanceArn = "arn:aws:sso:::instance/ssoins-1234567890abcdef"
            providerConfigRef = {name = "aws-identity", kind = "ProviderConfig"}
        }
        zitadel = {
            enabled = True
            orgId = "373268222482392664"
            projectId = "373410628280264299"
            providerConfigRef = {name = "zitadel", kind = "ProviderConfig"}
        }
        github = {
            enabled = True
            orgName = "hops-ops"
            providerConfigRef = {name = "github", kind = "ProviderConfig"}
        }
    }
}

_items = [
    # Organization is a binding point and must not compose external resources.
    metav1alpha1.CompositionTest {
        metadata.name = "organization-binds-identity-systems"
        spec = {
            compositionPath = "apis/organizations/composition.yaml"
            xrdPath = "apis/organizations/definition.yaml"
            timeoutSeconds = 120
            validate = False
            xr = _org_xr
            assertResources = [
                {
                    apiVersion = "hops.ops.com.ai/v1alpha1"
                    kind = "Organization"
                    status = {
                        ready = True
                        displayName = "Hops"
                        aws = {
                            enabled = True
                            identityStoreId = "d-1234567890"
                            instanceArn = "arn:aws:sso:::instance/ssoins-1234567890abcdef"
                        }
                        zitadel = {
                            enabled = True
                            orgId = "373268222482392664"
                            projectId = "373410628280264299"
                        }
                        github = {
                            enabled = True
                            orgName = "hops-ops"
                        }
                    }
                }
            ]
        }
    }

    # Nested GitHub teams set parentTeamId, and enabled systems compose group,
    # account assignment, repository grants, and a Zitadel project role.
    metav1alpha1.CompositionTest {
        metadata.name = "nested-team-composes-all-systems"
        spec = {
            compositionPath = "apis/teams/composition.yaml"
            xrdPath = "apis/teams/definition.yaml"
            timeoutSeconds = 120
            validate = False
            xr = {
                apiVersion = "hops.ops.com.ai/v1alpha1"
                kind = "Team"
                metadata = {name = "platform-sre", namespace = "default"}
                spec = {
                    organizationRef = {name = "hops"}
                    displayName = "Platform SRE"
                    parentTeam = "platform"
                    parentTeamId = "platform"
                    aws = {
                        enabled = True
                        region = "us-east-2"
                        identityStoreId = "d-1234567890"
                        instanceArn = "arn:aws:sso:::instance/ssoins-1234567890abcdef"
                        providerConfigRef = {name = "aws-identity", kind = "ProviderConfig"}
                        permissionSetAssignments = [{
                            permissionSetArn = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-sre"
                            accountIds = ["210987654321"]
                        }]
                    }
                    github = {
                        enabled = True
                        name = "platform-sre"
                        privacy = "closed"
                        providerConfigRef = {name = "github", kind = "ProviderConfig"}
                        repositories = [{name = "org-stack", permission = "maintain"}]
                    }
                    zitadel = {
                        enabled = True
                        orgId = "373268222482392664"
                        projectId = "373410628280264299"
                        roleKey = "platform-sre"
                        providerConfigRef = {name = "zitadel", kind = "ProviderConfig"}
                    }
                }
            }
            extraResources = [_org_xr]
            assertResources = [
                {
                    apiVersion = "identitystore.aws.m.upbound.io/v1beta1"
                    kind = "Group"
                    metadata.name = "platform-sre-aws-group"
                    spec.forProvider = {
                        identityStoreId = "d-1234567890"
                        displayName = "Platform SRE"
                        region = "us-east-2"
                    }
                }
                {
                    apiVersion = "ssoadmin.aws.m.upbound.io/v1beta1"
                    kind = "AccountAssignment"
                    metadata.name = "platform-sre-aws-210987654321-ps-sre"
                    spec.forProvider = {
                        principalType = "GROUP"
                        targetId = "210987654321"
                        permissionSetArn = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-sre"
                    }
                }
                {
                    apiVersion = "team.github.m.upbound.io/v1alpha1"
                    kind = "Team"
                    metadata.name = "platform-sre-github-team"
                    spec.forProvider = {
                        name = "platform-sre"
                        parentTeamId = "platform"
                        privacy = "closed"
                    }
                }
                {
                    apiVersion = "team.github.m.upbound.io/v1alpha1"
                    kind = "TeamRepository"
                    spec.forProvider = {
                        repository = "org-stack"
                        permission = "maintain"
                    }
                }
                {
                    apiVersion = "project.zitadel.m.crossplane.io/v1alpha1"
                    kind = "Role"
                    metadata.name = "platform-sre-zitadel-role"
                    spec.forProvider = {
                        roleKey = "platform-sre"
                        group = "platform-sre"
                        projectId = "373410628280264299"
                    }
                }
            ]
        }
    }

    # Active user with all three systems enabled receives accounts plus team
    # memberships and a Zitadel project grant.
    metav1alpha1.CompositionTest {
        metadata.name = "active-user-all-systems"
        spec = {
            compositionPath = "apis/users/composition.yaml"
            xrdPath = "apis/users/definition.yaml"
            timeoutSeconds = 120
            validate = False
            xr = {
                apiVersion = "hops.ops.com.ai/v1alpha1"
                kind = "User"
                metadata = {name = "alice", namespace = "default"}
                spec = {
                    organizationRef = {name = "hops"}
                    email = "alice@example.com"
                    firstName = "Alice"
                    lastName = "Example"
                    displayName = "Alice Example"
                    githubUsername = "alice-example"
                    enabled = True
                    teams = ["platform"]
                    aws = {
                        enabled = True
                        region = "us-east-2"
                        identityStoreId = "d-1234567890"
                        providerConfigRef = {name = "aws-identity", kind = "ProviderConfig"}
                        groupIds = {platform = "group-platform"}
                    }
                    zitadel = {
                        enabled = True
                        orgId = "373268222482392664"
                        projectId = "373410628280264299"
                        humanUserId = "zitadel-alice"
                        providerConfigRef = {name = "zitadel", kind = "ProviderConfig"}
                    }
                    github = {
                        enabled = True
                        providerConfigRef = {name = "github", kind = "ProviderConfig"}
                    }
                }
            }
            extraResources = [_org_xr]
            assertResources = [
                {
                    apiVersion = "identitystore.aws.m.upbound.io/v1beta1"
                    kind = "User"
                    metadata.name = "alice-aws-user"
                    spec.forProvider = {
                        userName = "alice@example.com"
                        emails.value = "alice@example.com"
                    }
                }
                {
                    apiVersion = "identitystore.aws.m.upbound.io/v1beta1"
                    kind = "GroupMembership"
                    metadata.name = "alice-aws-membership-platform"
                    spec.forProvider.groupId = "group-platform"
                }
                {
                    apiVersion = "user.zitadel.m.crossplane.io/v1alpha1"
                    kind = "HumanUser"
                    metadata.name = "alice-zitadel-user"
                    spec.forProvider.email = "alice@example.com"
                }
                {
                    apiVersion = "user.zitadel.m.crossplane.io/v1alpha1"
                    kind = "Grant"
                    metadata.name = "alice-zitadel-grant"
                    spec.forProvider = {
                        userId = "zitadel-alice"
                        roleKeys = ["platform"]
                    }
                }
                {
                    apiVersion = "user.github.m.upbound.io/v1alpha1"
                    kind = "Membership"
                    spec.forProvider.username = "alice-example"
                }
                {
                    apiVersion = "team.github.m.upbound.io/v1alpha1"
                    kind = "TeamMembership"
                    spec.forProvider = {
                        username = "alice-example"
                        teamId = "platform"
                    }
                }
            ]
        }
    }

    # Selective system toggles keep AWS accounts and skip Zitadel and GitHub.
    metav1alpha1.CompositionTest {
        metadata.name = "active-user-aws-only"
        spec = {
            compositionPath = "apis/users/composition.yaml"
            xrdPath = "apis/users/definition.yaml"
            timeoutSeconds = 120
            validate = False
            xr = {
                apiVersion = "hops.ops.com.ai/v1alpha1"
                kind = "User"
                metadata = {name = "bob", namespace = "default"}
                spec = {
                    email = "bob@example.com"
                    firstName = "Bob"
                    lastName = "Example"
                    enabled = True
                    teams = ["platform"]
                    aws = {
                        enabled = True
                        region = "us-east-2"
                        identityStoreId = "d-1234567890"
                        providerConfigRef = {name = "aws-identity", kind = "ProviderConfig"}
                        groupIds = {platform = "group-platform"}
                    }
                    zitadel.enabled = False
                    github.enabled = False
                }
            }
            assertResources = [
                {
                    apiVersion = "identitystore.aws.m.upbound.io/v1beta1"
                    kind = "User"
                    metadata.name = "bob-aws-user"
                    spec.forProvider.userName = "bob@example.com"
                }
                {
                    apiVersion = "identitystore.aws.m.upbound.io/v1beta1"
                    kind = "GroupMembership"
                    metadata.name = "bob-aws-membership-platform"
                }
            ]
        }
    }

    # Soft offboard preserves AWS and Zitadel accounts and omits memberships,
    # GitHub org access, and Zitadel grants.
    metav1alpha1.CompositionTest {
        metadata.name = "offboarded-user-preserves-accounts"
        spec = {
            compositionPath = "apis/users/composition.yaml"
            xrdPath = "apis/users/definition.yaml"
            timeoutSeconds = 120
            validate = False
            xr = {
                apiVersion = "hops.ops.com.ai/v1alpha1"
                kind = "User"
                metadata = {name = "alice", namespace = "default"}
                spec = {
                    email = "alice@example.com"
                    firstName = "Alice"
                    lastName = "Example"
                    displayName = "Alice Example"
                    githubUsername = "alice-example"
                    enabled = False
                    teams = ["platform"]
                    aws = {
                        enabled = True
                        region = "us-east-2"
                        identityStoreId = "d-1234567890"
                        providerConfigRef = {name = "aws-identity", kind = "ProviderConfig"}
                        groupIds = {platform = "group-platform"}
                    }
                    zitadel = {
                        enabled = True
                        orgId = "373268222482392664"
                        projectId = "373410628280264299"
                        humanUserId = "zitadel-alice"
                        providerConfigRef = {name = "zitadel", kind = "ProviderConfig"}
                    }
                    github = {
                        enabled = True
                        providerConfigRef = {name = "github", kind = "ProviderConfig"}
                    }
                }
            }
            assertResources = [
                {
                    apiVersion = "identitystore.aws.m.upbound.io/v1beta1"
                    kind = "User"
                    metadata.name = "alice-aws-user"
                    spec.forProvider.emails.value = "alice@example.com"
                }
                {
                    apiVersion = "user.zitadel.m.crossplane.io/v1alpha1"
                    kind = "HumanUser"
                    metadata.name = "alice-zitadel-user"
                    spec.forProvider.email = "alice@example.com"
                }
                {
                    apiVersion = "hops.ops.com.ai/v1alpha1"
                    kind = "User"
                    status.enabled = False
                }
            ]
        }
    }
]

items = _items
