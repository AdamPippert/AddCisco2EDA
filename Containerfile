# Execution Environment for AddCisco2EDA.
#
# The AAP 2.5 supported base already contains everything this playbook needs
# EXCEPT nokia.srlinux: ansible.controller, ansible.eda, cisco.ios,
# kubernetes.core, ansible.netcommon/utils, plus sshpass + ssh and all required
# python libs. So we just layer in nokia.srlinux. Building this way avoids
# ansible-builder's venv/pip introspection, which does not play well with this
# base image.
#
# Because cisco.ios is already present, NO rebuild is needed when attendees
# switch to a licensed Cisco IOL image (router_nos=cisco_iol).
FROM registry.redhat.io/ansible-automation-platform-25/ee-supported-rhel9:latest

USER root
RUN ansible-galaxy collection install nokia.srlinux \
        --collections-path /usr/share/ansible/collections \
    && ansible-galaxy collection list 2>/dev/null \
        | grep -iE "srlinux|cisco.ios|kubernetes.core|ansible.controller|ansible.eda"
USER 1000
