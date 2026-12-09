FROM archlinux/archlinux:base-devel-20260401.0.509693

# Install packages
RUN pacman -Syu --noconfirm \
    ansible \
    ansible-lint \
    git \
    fluxcd \
    opencode \
    opentofu \
    python-pip \
    sops \
    trivy \
    && rm -rf /var/cache/pacman/pkg/*

# Create venv for checkov
RUN python -m venv /opt/checkov-venv \
    && /opt/checkov-venv/bin/pip install --no-cache-dir checkov \
    && ln -sf /opt/checkov-venv/bin/checkov /usr/local/bin/checkov

# Generate dummy ~/.ssh/id_ed25519 file
RUN touch ~/.ssh/id_ed25519
RUN touch ~/.ssh/id_ed25519.pub