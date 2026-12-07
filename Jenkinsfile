pipeline {

    agent {
        label 'rootless-docker'
    }

    environment {
        JWT_SECRET = credentials('library-jwt-secret')
        ADMIN_PASSWORD = credentials('library-admin-password')
        ADMIN_EMAIL = credentials('library-admin-email')

        DOCKER_IMAGE_BACKEND = 'anjanalakmina/library-management-system-backend'
        DOCKER_IMAGE_FRONTEND = 'anjanalakmina/library-management-system-frontend'

        AZURE_VM_IP = '4.188.229.99'
    }

    stages {

        // ==========================================
        // 1. CHECKOUT
        // ==========================================

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        // ==========================================
        // 2. CHECK DOCKER
        // ==========================================

        stage('Check Docker') {
            steps {
                sh '''
                    docker --version
                    docker compose version
                '''
            }
        }

        // ==========================================
        // 3. CHECK ANSIBLE
        // ==========================================

        stage('Check Ansible') {
            steps {
                sh '''
                    ansible --version
                    ansible-playbook --version
                    ansible-galaxy collection list community.docker
                '''
            }
        }

        // ==========================================
        // 4. VALIDATE CONFIGURATION
        // ==========================================

        stage('Validate Configuration') {
            steps {
                sh '''
                    docker compose config --quiet
                '''
            }
        }

        // ==========================================
        // 5. BUILD DOCKER IMAGES
        // ==========================================

        stage('Build') {
            steps {
                sh '''
                    docker compose build
                '''
            }
        }

        // ==========================================
        // 6. PUSH TO DOCKER HUB
        // ==========================================

        stage('Push to Docker Hub') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKERHUB_USERNAME',
                        passwordVariable: 'DOCKERHUB_TOKEN'
                    )
                ]) {

                    sh '''
                        set +x

                        echo "$DOCKERHUB_TOKEN" | docker login \
                            -u "$DOCKERHUB_USERNAME" \
                            --password-stdin

                        docker compose push

                        docker logout
                    '''
                }
            }
        }

        // ==========================================
        // 7. DEPLOY TO AZURE
        // ==========================================

        stage('Deploy to Azure') {
            steps {

                withCredentials([

                    sshUserPrivateKey(
                        credentialsId: 'azure-vm-ssh',
                        keyFileVariable: 'SSH_KEY',
                        usernameVariable: 'SSH_USER'
                    ),

                    string(
                        credentialsId: 'ansible-vault-password',
                        variable: 'ANSIBLE_VAULT_PASSWORD'
                    )

                ]) {

                    sh '''
                        set +x

                        VAULT_PASS_FILE=$(mktemp)
                        EXTRA_VARS_FILE=$(mktemp)

                        trap 'rm -f "$VAULT_PASS_FILE" "$EXTRA_VARS_FILE"' EXIT

                        printf '%s' "$ANSIBLE_VAULT_PASSWORD" > "$VAULT_PASS_FILE"

                        chmod 600 "$VAULT_PASS_FILE"

                        python3 - "$EXTRA_VARS_FILE" <<'PY'
import json
import os
import sys

variables = {
    "jwt_secret": os.environ["JWT_SECRET"],
    "admin_password": os.environ["ADMIN_PASSWORD"],
    "admin_email": os.environ["ADMIN_EMAIL"]
}

with open(sys.argv[1], "w") as file:
    json.dump(variables, file)
PY

                        chmod 600 "$EXTRA_VARS_FILE"

                        ansible-playbook \
                            -i ansible/inventory.ini \
                            ansible/deploy.yml \
                            --private-key "$SSH_KEY" \
                            --user "$SSH_USER" \
                            --vault-password-file "$VAULT_PASS_FILE" \
                            --extra-vars "@$EXTRA_VARS_FILE"
                    '''
                }
            }
        }

        // ==========================================
        // 8. VERIFY AZURE DEPLOYMENT
        // ==========================================

        stage('Verify Azure Deployment') {
            steps {
                sh '''
                    echo "Checking Azure VM deployment..."

                    curl --fail --retry 5 --retry-delay 5 \
                        --retry-connrefused \
                        http://${AZURE_VM_IP}/

                    echo "Frontend deployment verified successfully!"
                '''
            }
        }

    }

    // ==========================================
    // POST ACTIONS
    // ==========================================

    post {

        success {
            echo '''
            ========================================
                 CI/CD PIPELINE SUCCESSFUL!
            ========================================
            Docker Build       : SUCCESS
            Docker Hub Push    : SUCCESS
            Azure Deployment   : SUCCESS
            Deployment Verify  : SUCCESS
            ========================================
            '''
        }

        failure {
            echo '''
            ========================================
                    CI/CD PIPELINE FAILED!
            ========================================
            Check Jenkins Console Output
            to identify the failed stage.
            ========================================
            '''
        }

        always {
            echo 'Pipeline execution completed.'
        }

    }

}
