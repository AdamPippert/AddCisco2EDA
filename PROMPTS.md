# Writing your demo playbook (with Claude)

Once `site.yml` has run, you have 1–2 routers registered in AAP under the
**Network Lab Routers** inventory (group `srlinux`, or `ios` if you used Cisco
IOL). Now write a playbook that does something interesting with them.

## What the routers give you

| | Nokia SR Linux (default) | Cisco IOL (`router_nos=cisco_iol`) |
|---|---|---|
| Collection | `nokia.srlinux` | `cisco.ios` |
| Connection | `ansible.netcommon.httpapi` (JSON-RPC) | `ansible.netcommon.network_cli` |
| Also exposes | gNMI :57400, SSH :22 | SSH :22, NETCONF :830 |
| Login | `admin` / _SR Linux factory default (see README)_ | `admin` / _Cisco IOL password (see README)_ |
| In-cluster host | `r1.network-lab.svc`, `r2.network-lab.svc` | same |

Start from the files in `examples/` and extend them.

## Prompts you can paste into Claude

> I have 2 Nokia SR Linux routers registered in Ansible Automation Platform in
> the inventory "Network Lab Routers" (group `srlinux`), reachable in-cluster at
> `r1.network-lab.svc` and `r2.network-lab.svc` over JSON-RPC using the
> `nokia.srlinux` collection (user `admin`). Write an idempotent playbook that
> configures a BGP peering between r1 and r2 over their loopbacks and verifies
> the session is established.

> Write an Event-Driven Ansible rulebook that watches for an interface flapping
> on my SR Linux routers (syslog source on port 5140) and, after 3 flaps in 60
> seconds, opens a ticket and disables the interface. Then write the Controller
> playbook that performs the disable.

> Convert `examples/srlinux/02_add_loopback.yml` to the Cisco IOS equivalent
> using the `cisco.ios` collection, for when I switch `router_nos` to `cisco_iol`.

## Tips for Claude

- Tell it the collection (`nokia.srlinux` vs `cisco.ios`) — the modules differ.
- Mention "idempotent" and "runs as an AAP job template" so it targets the
  inventory group rather than hard-coding hosts.
- The routers are ephemeral pods — re-running `site.yml` re-creates them clean.
