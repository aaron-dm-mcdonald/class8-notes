
#!/bin/bash

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m'

# Package manager status
PACKAGE_UPDATE_STATUS="Not attempted"
PACKAGE_UPDATE_OUTPUT=""

# Terraform minimum version
REQUIRED_VERSION="1.15.0"

# Directory and .gitignore location
TARGET_DIR="$HOME/Documents/TheoWAF/class8/SEIR_Foundations/AWS/Terraform"
GITIGNORE_PATH="$TARGET_DIR/.gitignore"
GITIGNORE_URL="https://raw.githubusercontent.com/aaron-dm-mcdonald/class8-notes/refs/heads/main/terraform/terraform-basics/.gitignore"

#####################################
# Error handler
fail() {
    echo -e "${RED}ERROR: $1${NC}"
    echo -e "${RED}Reason: $2${NC}"
    echo -e "${RED}Fix: $3${NC}"
    exit 1
}

#####################################
# Version comparison
version_lt() {
    [ "$(printf '%s\n' "$2" "$1" | sort -V | head -n 1)" = "$1" ] && \
    [ "$1" != "$2" ]
}

#####################################
# Extract Terraform version
get_terraform_version() {
    echo "$1" | grep -oE '^Terraform v[0-9]+\.[0-9]+\.[0-9]+' | \
        head -n 1 | sed 's/Terraform v//'
}

#####################################
# Main
main() {

    #####################################
    # Check AWS CLI installation
    echo "=== Checking AWS CLI Installation ==="

    if aws --version 2>&1; then
        echo "AWS CLI is installed"
    else
        fail "'aws --version' failed" \
             "AWS CLI is not installed or is not in your PATH" \
             "Install AWS CLI and verify your PATH"
    fi

    #####################################
    # Check AWS configuration
    echo ""
    echo "=== Checking if AWS CLI is Configured ==="

    if ! AWS_CONFIG=$(aws configure list 2>&1); then
        fail "'aws configure list' failed" \
             "$AWS_CONFIG" \
             "Check your AWS CLI installation and configuration"
    fi

    if echo "$AWS_CONFIG" | grep -E "access_key|secret_key|region" | grep -q "<not set>"; then
        fail "AWS CLI is not configured properly" \
             "Required AWS configuration settings are not set" \
             "Run 'aws configure' per the installation document"
    else
        echo "AWS CLI is configured"
    fi

    #####################################
    # Verify AWS authentication
    echo ""
    echo "=== Verifying AWS Authentication ==="

    if aws sts get-caller-identity; then
        echo "AWS authentication successful"
    else
        fail "'aws sts get-caller-identity' failed" \
             "Cannot authenticate with AWS" \
             "Check your AWS credentials and permissions"
    fi

    #####################################
    # Check Terraform installation/version
    echo ""
    echo "=== Checking Terraform Installation ==="

    if ! TERRAFORM_VERSION_OUTPUT=$(terraform --version 2>&1); then
        fail "'terraform --version' failed" \
             "$TERRAFORM_VERSION_OUTPUT" \
             "Install Terraform and verify your PATH"
    fi

    TERRAFORM_VERSION=$(get_terraform_version "$TERRAFORM_VERSION_OUTPUT")

    if [ -z "$TERRAFORM_VERSION" ]; then
        fail "Could not determine Terraform version" \
             "Unexpected output from terraform --version" \
             "Verify your Terraform installation"
    fi

    echo "$TERRAFORM_VERSION_OUTPUT"
    echo "Installed Terraform version: $TERRAFORM_VERSION"

    #####################################
    # Update Terraform if below required version
    echo ""
    echo "=== Checking Whether Terraform Needs Updating ==="

    if version_lt "$TERRAFORM_VERSION" "$REQUIRED_VERSION"; then

        echo "Terraform is below $REQUIRED_VERSION. Update required."

        if command -v choco &> /dev/null; then
            echo "Found Chocolatey, updating Terraform..."

            if PACKAGE_UPDATE_OUTPUT=$(choco upgrade terraform -y < /dev/null 2>&1); then
                PACKAGE_UPDATE_STATUS="Success"
            else
                PACKAGE_UPDATE_STATUS="Failed"
            fi

        elif command -v brew &> /dev/null; then
            echo "Found Homebrew, updating Terraform..."

            if PACKAGE_UPDATE_OUTPUT=$(brew update 2>&1 && brew upgrade hashicorp/tap/terraform < /dev/null 2>&1); then
                PACKAGE_UPDATE_STATUS="Success"
            else
                PACKAGE_UPDATE_STATUS="Failed"
            fi

        else
            PACKAGE_UPDATE_STATUS="Skipped: No supported package manager found"
        fi

        #####################################
        # Verify Terraform update
        if [ "$PACKAGE_UPDATE_STATUS" = "Success" ]; then

            echo ""
            echo "=== Verifying Terraform Update ==="

            if ! UPDATED_VERSION_OUTPUT=$(terraform --version 2>&1); then
                PACKAGE_UPDATE_STATUS="Verification failed"
                PACKAGE_UPDATE_OUTPUT="Terraform update command succeeded, but terraform --version failed: $UPDATED_VERSION_OUTPUT"
            else
                UPDATED_VERSION=$(get_terraform_version "$UPDATED_VERSION_OUTPUT")

                if [ -z "$UPDATED_VERSION" ]; then
                    PACKAGE_UPDATE_STATUS="Verification failed"
                    PACKAGE_UPDATE_OUTPUT="Could not determine Terraform version after update."
                elif version_lt "$UPDATED_VERSION" "$REQUIRED_VERSION"; then
                    PACKAGE_UPDATE_STATUS="Verification failed"
                    PACKAGE_UPDATE_OUTPUT="Update completed, but installed version is still $UPDATED_VERSION. Required: $REQUIRED_VERSION or newer."
                else
                    echo "Terraform successfully updated to version $UPDATED_VERSION"
                fi
            fi
        fi

    else
        PACKAGE_UPDATE_STATUS="Skipped: Terraform version is $REQUIRED_VERSION or newer"
        echo "Terraform is already at or above $REQUIRED_VERSION. Skipping update."
    fi

    #####################################
    # Check TheoWAF directory
    echo ""
    echo "=== Checking TheoWAF Directory ==="

    if [ -d "$TARGET_DIR" ]; then
        echo "Directory already exists: $TARGET_DIR"
    else
        if mkdir -p "$TARGET_DIR"; then
            echo "Created directory: $TARGET_DIR"
        else
            fail "'mkdir -p $TARGET_DIR' failed" \
                 "Permission denied or invalid path" \
                 "Check directory permissions or path validity"
        fi
    fi

    #####################################
    # Check/download .gitignore
    echo ""
    echo "=== Checking .gitignore File ==="

    TEMP_FILE=$(mktemp "$TARGET_DIR/.gitignore.tmp.XXXXXX") || \
        fail "Could not create temporary file" \
             "Unable to create a temporary file in $TARGET_DIR" \
             "Check directory permissions"

    trap 'rm -f "$TEMP_FILE"' EXIT

    if curl -f --ssl-no-revoke -sS -o "$TEMP_FILE" "$GITIGNORE_URL"; then

        if [ ! -s "$TEMP_FILE" ]; then
            fail "Downloaded .gitignore is empty" \
                 "The remote file returned no content" \
                 "Verify the GitHub URL"
        fi

        if [ -f "$GITIGNORE_PATH" ] && cmp -s "$GITIGNORE_PATH" "$TEMP_FILE"; then
            echo ".gitignore is already up to date. No changes needed."
        else

            # Preserve existing permissions where possible
            if [ -f "$GITIGNORE_PATH" ]; then
                chmod --reference="$GITIGNORE_PATH" "$TEMP_FILE" 2>/dev/null || true
            fi

            if mv -f "$TEMP_FILE" "$GITIGNORE_PATH"; then
                echo ".gitignore successfully created/updated."
            else
                fail "Could not save .gitignore" \
                     "Unable to move the downloaded file into place" \
                     "Check directory permissions"
            fi
        fi

    else
        fail "'curl' failed to download .gitignore" \
             "Could not download the file, possibly due to a network issue" \
             "Check your internet connection and verify the URL"
    fi

    #####################################
    # Final summary
    echo ""
    echo "=== Script Summary ==="

    case "$PACKAGE_UPDATE_STATUS" in

        "Failed"|"Verification failed")
            echo -e "${RED}ERROR: Terraform update problem${NC}"
            echo -e "${RED}Package manager output:${NC}"
            echo -e "${RED}${PACKAGE_UPDATE_OUTPUT}${NC}"
            ;;

        "Skipped: No supported package manager found")
            echo -e "${YELLOW}WARNING: No Chocolatey or Homebrew found. Terraform update skipped.${NC}"
            ;;

        *)
            echo -e "${GREEN}SUCCESS: All operations completed successfully!${NC}"
            ;;
    esac

    if [ "$PACKAGE_UPDATE_STATUS" = "Failed" ] || \
       [ "$PACKAGE_UPDATE_STATUS" = "Verification failed" ]; then
        echo -e "${YELLOW}All other operations completed successfully.${NC}"
    fi

    echo ""
    echo "Package update status: $PACKAGE_UPDATE_STATUS"
    echo ".gitignore saved to: $GITIGNORE_PATH"
}

main "$@"
