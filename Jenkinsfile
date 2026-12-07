cat > Jenkinsfile <<'EOF'
pipeline {
    agent {
        label 'rootless-docker'
    }

    environment {
        JWT_SECRET = credentials('library-jwt-secret')
        ADMIN_PASSWORD = credentials('library-admin-password')
    }

    options {
        skipDefaultCheckout()
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Check Docker') {
            steps {
                sh 'docker --version'
                sh 'docker compose version'
            }
        }

        stage('Check Ansible') {
            steps {
                sh 'ansible --version'
                sh 'ansible-playbook --version'
                sh 'ansible-galaxy collection list community.docker'
            }
        }

        stage('Validate Configuration') {
            steps {
                sh 'docker compose config --quiet'
            }
        }

        stage('Build') {
            steps {
                sh 'docker compose build'
            }
        }

        stage('Push to Docker Hub') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-credentials',
                    usernameVariable: 'DOCKERHUB_USERNAME',
                    passwordVariable: 'DOCKERHUB_TOKEN'
                )]) {
                    sh '''
                        set +x
                        trap 'docker logout >/dev/null 2>&1 || true' EXIT

                        echo "$DOCKERHUB_TOKEN" | docker login \
                            -u "$DOCKERHUB_USERNAME" --password-stdin

                        docker compose push
                    '''
                }
            }
        }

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

with open(sys.argv[1], "w") as f:
    json.dump({
        "jwt_secret": os.environ["JWT_SECRET"],
        "admin_password": os.environ["ADMIN_PASSWORD"]
    }, f)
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

        stage('Verify Azure Deployment') {
            steps {
                sh '''
                    curl --fail --silent --show-error \
                        --retry 5 \
                        --retry-delay 5 \
                        http://4.188.229.99/
                '''
            }
        }
    }

    post {
        success {
            echo 'CI/CD successful! Application deployed to Azure.'
        }

        failure {
            echo 'CI/CD failed! Check the Console Output.'
        }
    }
}
EOF
