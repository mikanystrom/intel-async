#!/bin/bash
#
# Setup script for the cast3dev agent environment.
# Run as: sudo bash setup-agent-env.sh
#
# Creates a unix user 'cast3dev' with its own repo clone,
# configured for Claude Code in YOLO mode. Agents run as
# cast3dev and can write freely to their repo. The main
# user (mika) can read and write via a shared group (cast3team).
#

set -euo pipefail

AGENT_USER="cast3dev"
AGENT_HOME="/Users/${AGENT_USER}"
AGENT_REPO="${AGENT_HOME}/repo"
MAIN_USER="mika"
MAIN_REPO="/Users/${MAIN_USER}/cm3/intel-async"
SHARED_GROUP="cast3team"

echo "=== CAST-3 Agent Environment Setup ==="
echo ""

# --- Step 1: Create shared group ---
echo "Step 1: Creating shared group '${SHARED_GROUP}'..."
if dscl . -read /Groups/${SHARED_GROUP} > /dev/null 2>&1; then
    echo "  Group '${SHARED_GROUP}' already exists, skipping."
else
    LAST_GID=$(dscl . -list /Groups PrimaryGroupID | awk '{print $2}' | sort -n | tail -1)
    NEW_GID=$((LAST_GID + 1))
    dscl . -create /Groups/${SHARED_GROUP}
    dscl . -create /Groups/${SHARED_GROUP} PrimaryGroupID ${NEW_GID}
    echo "  Created group '${SHARED_GROUP}' with GID ${NEW_GID}."
fi
dscl . -append /Groups/${SHARED_GROUP} GroupMembership ${MAIN_USER} 2>/dev/null || true
dscl . -append /Groups/${SHARED_GROUP} GroupMembership ${AGENT_USER} 2>/dev/null || true
echo "  Both '${MAIN_USER}' and '${AGENT_USER}' are in '${SHARED_GROUP}'."

# --- Step 2: Create agent user ---
echo ""
echo "Step 2: Creating user '${AGENT_USER}'..."
if id ${AGENT_USER} > /dev/null 2>&1; then
    echo "  User '${AGENT_USER}' already exists, skipping creation."
else
    LAST_UID=$(dscl . -list /Users UniqueID | awk '{print $2}' | sort -n | tail -1)
    NEW_UID=$((LAST_UID + 1))

    sysadminctl -addUser ${AGENT_USER} \
        -fullName "CAST-3 Development Agent" \
        -shell /bin/zsh \
        -home ${AGENT_HOME} \
        -UID ${NEW_UID} \
        -password "$(openssl rand -base64 32)"

    echo "  Created user '${AGENT_USER}' with UID ${NEW_UID}."
fi

# --- Step 3: Set up home directory ---
echo ""
echo "Step 3: Setting up home directory..."
mkdir -p ${AGENT_HOME}
chown ${AGENT_USER}:${SHARED_GROUP} ${AGENT_HOME}
chmod 775 ${AGENT_HOME}
echo "  ${AGENT_HOME} owned by ${AGENT_USER}:${SHARED_GROUP}, mode 775."

# --- Step 4: Safe directory for git ---
echo ""
echo "Step 4: Configuring git safe.directory..."
sudo -u ${AGENT_USER} env HOME=${AGENT_HOME} \
    git config --global --add safe.directory '*'
echo "  Configured safe.directory='*' for ${AGENT_USER}."

# --- Step 5: Clone the repo ---
echo ""
echo "Step 5: Cloning repo..."
if [ -d "${AGENT_REPO}/.git" ]; then
    echo "  Repo already exists at ${AGENT_REPO}, pulling latest."
    sudo -u ${AGENT_USER} env HOME=${AGENT_HOME} \
        git -C ${AGENT_REPO} fetch origin
else
    sudo -u ${AGENT_USER} env HOME=${AGENT_HOME} \
        git clone --branch csp-decomposition \
        ${MAIN_REPO} ${AGENT_REPO}
    echo "  Cloned to ${AGENT_REPO}."
fi

# Set group ownership on the clone
chgrp -R ${SHARED_GROUP} ${AGENT_REPO}
chmod -R g+rwX ${AGENT_REPO}

# --- Step 6: Create agent branches ---
echo ""
echo "Step 6: Creating agent branches..."
cd ${AGENT_REPO}
for BRANCH in cast3-agent-a cast3-agent-b cast3-agent-c cast3-agent-d; do
    if sudo -u ${AGENT_USER} env HOME=${AGENT_HOME} \
        git show-ref --verify --quiet refs/heads/${BRANCH} 2>/dev/null; then
        echo "  Branch '${BRANCH}' already exists."
    else
        sudo -u ${AGENT_USER} env HOME=${AGENT_HOME} \
            git branch ${BRANCH} csp-decomposition
        echo "  Created branch '${BRANCH}'."
    fi
done

# --- Step 7: Set up git config ---
echo ""
echo "Step 7: Configuring git for ${AGENT_USER}..."
sudo -u ${AGENT_USER} env HOME=${AGENT_HOME} \
    git -C ${AGENT_REPO} config user.name "CAST-3 Agent"
sudo -u ${AGENT_USER} env HOME=${AGENT_HOME} \
    git -C ${AGENT_REPO} config user.email "cast3-agent@localhost"
# Ensure new files get the shared group
sudo -u ${AGENT_USER} env HOME=${AGENT_HOME} \
    git -C ${AGENT_REPO} config core.sharedRepository group

# --- Step 8: Set up Claude Code config ---
echo ""
echo "Step 8: Setting up Claude Code config..."
CLAUDE_DIR="${AGENT_HOME}/.claude"
mkdir -p ${CLAUDE_DIR}

cat > ${CLAUDE_DIR}/settings.json << 'SETTINGS_EOF'
{
  "permissions": {
    "allow": [
      "Bash(*)",
      "Read(*)",
      "Write(*)",
      "Edit(*)",
      "Glob(*)",
      "Grep(*)"
    ],
    "deny": []
  }
}
SETTINGS_EOF

chown -R ${AGENT_USER}:${SHARED_GROUP} ${CLAUDE_DIR}
chmod -R 775 ${CLAUDE_DIR}
echo "  Created ${CLAUDE_DIR}/settings.json with YOLO permissions."

# --- Step 9: Add agent repo as remote in main repo ---
echo ""
echo "Step 9: Adding agent repo as remote in main repo..."
cd ${MAIN_REPO}
if git remote get-url cast3dev > /dev/null 2>&1; then
    echo "  Remote 'cast3dev' already exists."
else
    git remote add cast3dev ${AGENT_REPO}
    echo "  Added remote 'cast3dev' -> ${AGENT_REPO}."
fi

# --- Step 10: API key ---
echo ""
echo "Step 10: API key setup..."
echo "  NOTE: You must manually set up the Claude API key for ${AGENT_USER}."
echo "  Recommended: copy your credentials file:"
echo ""
echo "    sudo cp /Users/${MAIN_USER}/.claude/.credentials ${CLAUDE_DIR}/.credentials"
echo "    sudo chown ${AGENT_USER}:${SHARED_GROUP} ${CLAUDE_DIR}/.credentials"
echo ""

# --- Summary ---
echo "=== Setup Complete ==="
echo ""
echo "Agent environment:"
echo "  User:     ${AGENT_USER}"
echo "  Home:     ${AGENT_HOME}"
echo "  Repo:     ${AGENT_REPO}"
echo "  Group:    ${SHARED_GROUP} (${MAIN_USER} + ${AGENT_USER})"
echo "  Branches: cast3-agent-{a,b,c,d}"
echo "  Mode:     775 (owner+group read/write, others read)"
echo ""
echo "To run an agent:"
echo "  sudo -u ${AGENT_USER} env HOME=${AGENT_HOME} -i"
echo "  cd ${AGENT_REPO}"
echo "  git checkout cast3-agent-a"
echo "  claude --dangerously-skip-permissions"
echo ""
echo "To review agent work:"
echo "  cd ${MAIN_REPO}"
echo "  git fetch cast3dev"
echo "  git log cast3dev/cast3-agent-a"
echo "  git diff csp-decomposition..cast3dev/cast3-agent-a"
echo ""
echo "To merge approved work:"
echo "  git merge cast3dev/cast3-agent-a"
echo ""
