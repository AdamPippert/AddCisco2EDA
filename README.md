# AddCisco2EDA — attendee guide

This repo adds **1 or 2 routers** to *your* workshop environment so you can write
demo playbooks against real network devices — including Event-Driven Ansible
(EDA) use cases.

You run it **from Ansible Automation Platform (AAP)** as a Job Template. A survey
asks how many routers you want. When it finishes you have routers deployed on
your OpenShift cluster and registered in your AAP inventory, ready to automate.

> **About the routers:** by default these are **Nokia SR Linux** containers (free,
> run on any OpenShift cluster, no special license). Workshop clusters can't run
> Cisco VM images (no virtualization layer), so SR Linux is the working default.
> If your team has a Cisco Modeling Labs (CML) license you can switch to real
> Cisco IOS — see [Optional: use real Cisco IOS](#optional-use-real-cisco-ios).
> Everything below is identical either way.

---

## What you need before you start

From your workshop **Demo Access Details** page (the catalog page you were given),
you have:

- **OpenShift**: Console URL, API URL, and `admin` + password.
- **AAP**: URL, `admin` + password.
- **A Git server** (Gitea in most workshops, or use GitHub) to host this repo.

You'll also need the `oc` CLI **only** for one optional step (getting a token).
Everything else is done in the AAP web UI.

⏱️ ~10 minutes to set up, ~3 minutes per run.

---

## Step 1 — Put this repo in your Git server

AAP pulls playbooks from Git, so the repo needs a URL AAP can reach.

1. Create a new repository in your Gitea (or GitHub), e.g. `add-cisco-2-eda`.
2. Push the contents of this folder to it.

```bash
cd AddCisco2EDA
git init && git add . && git commit -m "AddCisco2EDA"
git remote add origin <YOUR_GIT_REPO_URL>
git push -u origin main
```

Copy the repo's **HTTPS clone URL** — you'll paste it into AAP next.

---

## Step 2 — Create two credentials in AAP

In the AAP UI go to **Automation Execution → Infrastructure → Credentials →
Create credential**, and make these two.

### 2a. OpenShift access (so the playbook can deploy the router pods)

| Field | Value |
|---|---|
| Name | `My OpenShift` |
| Credential type | **OpenShift or Kubernetes API Bearer Token** |
| OpenShift or Kubernetes API Endpoint | your **API URL** (e.g. `https://api.cluster-xxxx:6443`) |
| API authentication bearer token | your token — see below |
| Verify SSL | **uncheck** (workshop clusters use self-signed certs) |

**Get the bearer token** one of two ways:

- *Console:* open the OpenShift Console → click your username (top right) →
  **Copy login command** → **Display Token** → copy the value after `--token=`.
- *CLI:* `oc login <API_URL> -u admin -p <password> --insecure-skip-tls-verify`
  then `oc whoami -t`.

### 2b. AAP itself (so the playbook can register the routers in inventory)

| Field | Value |
|---|---|
| Name | `My AAP` |
| Credential type | **Red Hat Ansible Automation Platform** |
| Red Hat Ansible Automation Platform | your **AAP URL** |
| Username | `admin` |
| Password | your AAP password |
| Verify SSL | **uncheck** |

---

## Step 3 — Add the Project (points AAP at your repo)

**Automation Execution → Projects → Create project**

| Field | Value |
|---|---|
| Name | `AddCisco2EDA` |
| Source Control Type | **Git** |
| Source Control URL | the repo URL from Step 1 |
| (private repo) Source Control Credential | a Git credential, if needed |

Save and wait for the project to **Sync** (status turns green).

---

## Step 4 — Create the Job Template

**Automation Execution → Templates → Create template → Create job template**

| Field | Value |
|---|---|
| Name | `Add Routers` |
| Job Type | Run |
| Inventory | any inventory (the playbook targets `localhost`; pick **Demo Inventory**) |
| Project | `AddCisco2EDA` |
| Playbook | **`site.yml`** |
| Execution Environment | one with `kubernetes.core` + `ansible.controller` (see [Execution Environment](#execution-environment) if unsure) |
| Credentials | attach **both** `My OpenShift` and `My AAP` from Step 2 |

Save.

### Add the survey

On the job template, open the **Survey** tab → **Edit survey** → **Import** and
choose **`survey.json`** from this repo. Toggle the survey **On**. Save.

The survey asks: **how many routers (1 or 2)**, which network OS (leave
`srlinux`), and whether to register in inventory / wire EDA (leave both on).

---

## Step 5 — Launch it

Click **Launch** on the `Add Routers` template. Pick **1** or **2** routers in
the survey and launch.

A successful run ends with a green job and a summary like:

```
1 srlinux router(s) deployed to namespace 'network-lab'.
In-cluster SSH: ['r1.network-lab.svc:22']
Registered in AAP inventory: Network Lab Routers
```

---

## Step 6 — Confirm your routers

**Automation Execution → Infrastructure → Inventories → Network Lab Routers →
Hosts.** You should see `r1` (and `r2` if you chose 2), in group `srlinux`.

Each router is reachable **inside the cluster** at:

| Router | Address | SSH login |
|---|---|---|
| r1 | `r1.network-lab.svc` | `admin` / _see [Router credentials](#router-credentials)_ |
| r2 | `r2.network-lab.svc` | `admin` / _see [Router credentials](#router-credentials)_ |

(Ports: SSH `22`, gNMI `57400`, JSON-RPC `80`/`443`.)

### Router credentials

The playbook never hardcodes router passwords. Supply them at run time:

- **SR Linux** (`admin` user): set the **SR Linux admin password** survey field, or
  export `SRLINUX_ADMIN_PASSWORD` for a laptop run. A freshly started srlinux
  container uses Nokia's published factory default — see the
  [SR Linux admin user documentation](https://documentation.nokia.com/srlinux/) —
  unless your image overrides it.
- **Cisco IOL** (`admin` user): set the **Cisco IOL password** survey field, or
  export `CISCO_IOL_PASSWORD`.

These are lab containers; rotate or override the defaults for any non-throwaway use.

---

## Step 7 — Write your demo playbook

This is the point of the whole exercise. The routers are in the **Network Lab
Routers** inventory (group `srlinux`), so a playbook just targets that group.

1. Look at the starters in [`examples/srlinux/`](examples/srlinux/).
2. Read [`PROMPTS.md`](PROMPTS.md) for ready-to-paste prompts (including using
   Claude to generate playbooks).
3. Put your new playbook in this repo, push, re-sync the Project, and run it as a
   new Job Template against the `srlinux` group.

Example you can run immediately — create a job template on
`examples/srlinux/01_show_facts.yml` with the **Network Lab Routers** inventory
and the `My AAP` credential, and launch it.

---

## Run it from your laptop instead (optional)

If you'd rather not use the AAP UI:

```bash
# 1. Log into your cluster
oc login <API_URL> -u admin -p <password> --insecure-skip-tls-verify

# 2. Point at your AAP
export CONTROLLER_HOST=<YOUR_AAP_URL>
export CONTROLLER_OAUTH_TOKEN=<token>     # AAP UI: user > Tokens, or your password via -e

# 3. Install collections + run
ansible-galaxy collection install -r collections/requirements.yml
ansible-playbook site.yml -e router_count=2 -e use_port_forward=true
```

`use_port_forward=true` is required for laptop runs (it tunnels to each router
to push config). You need `oc` and `sshpass` installed locally.

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| Job fails at a `kubernetes.core` task with an auth/connection error | The OpenShift credential token expired or **Verify SSL** is on. Recreate the token (Step 2a). |
| Job fails registering hosts in AAP | The `My AAP` credential isn't attached, or its password/URL is wrong. |
| Routers deploy but config push is skipped ("NOT applied") | Your Execution Environment lacks `sshpass`. Routers still work via SSH on **factory config** (`admin` / the [SR Linux factory default](#router-credentials)); to enable JSON-RPC/loopback automatically, use the EE below. |
| `nokia.srlinux` demo playbook can't connect | JSON-RPC must be enabled on the router. It's enabled by the config push in Step 5 — if that was skipped, use the EE below, or SSH in and run `enter candidate; set / system json-rpc-server admin-state enable network-instance mgmt http admin-state enable; commit now`. |
| Want to start over | Re-launch `Add Routers`. It's idempotent; routers are throwaway pods. To remove them entirely: `oc delete project network-lab`. |

---

## Execution Environment

Build one EE once and select it on every Job Template. The AAP 2.5 **supported
base image already contains** `ansible.controller`, `ansible.eda`, `cisco.ios`,
`kubernetes.core`, `ansible.netcommon`/`utils`, plus `sshpass` + `ssh` and all
the required Python libs — so the build ([`Containerfile`](Containerfile)) only
layers in **`nokia.srlinux`**. Because `cisco.ios` is already there, **no EE
rebuild is needed when you add a Cisco IOL license and switch to
`router_nos=cisco_iol`.**

```bash
podman login registry.redhat.io          # base image is gated (Customer Portal login)

./build-ee.sh                             # build only -> add-cisco2eda-ee:latest
REGISTRY=quay.io/<you> ./build-ee.sh      # build + push to an external registry
./build-ee.sh --openshift                 # build + push to the cluster's internal registry
```

The script prints the exact image path to paste when you create the Execution
Environment in AAP (**Automation Execution → Infrastructure → Execution
Environments → Create**). Prereqs: `podman` (and `oc` for `--openshift`).

> Built and verified on Fedora 43 / podman: a `podman build -f Containerfile`
> produces a ~2.4 GB image with `nokia.srlinux 1.1.0` on top of the supported
> base. (We use a plain `Containerfile` rather than `ansible-builder` because
> that base image's Python layout doesn't play well with ansible-builder's
> pip/venv introspection.)

If you run `site.yml` on the **stock** supported EE instead, the deploy and
inventory registration still work — you only lose the automatic SR Linux
pre-config (routers stay on factory config; the troubleshooting table shows how
to enable JSON-RPC manually) and your `nokia.srlinux` demo playbooks until you
add that collection.

---

## Optional: use real Cisco IOS

If your team has a **Cisco Modeling Labs (CML)** license, you can run genuine
Cisco IOS instead of SR Linux:

1. Build a container image from your CML **IOL** image and push it to a registry
   your cluster can pull from. *(IOL images are licensed for use within CML and
   are not redistributable — keep the image private.)*
2. When you launch, set the survey **Network OS** to `cisco_iol` and fill in
   **Cisco IOL image** with your registry path.

Everything else is the same — the routers land in the same inventory, just in
group `ios`, and you automate them with the `cisco.ios` collection (see
[`examples/cisco_ios/`](examples/cisco_ios/)).

---

## What this repo contains

```
site.yml                  # the playbook your Job Template runs
survey.json               # import into the Job Template (router count, NOS, ...)
Containerfile             # build the EE (adds nokia.srlinux to the supported base)
build-ee.sh               # build + push the EE
roles/cisco_routers/      # deploy + configure + register + EDA wiring
eda/                      # starter rulebook + remediation playbook
examples/                 # starter playbooks you extend (srlinux + cisco_ios)
PROMPTS.md                # how to write your demo playbook (with Claude)
```
