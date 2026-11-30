
pipeline {
agent {
label 'rootless-user-agent'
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

stage('Deploy') {
steps {
sh 'docker compose up -d --wait'
}
}

stage('Verify Deployment') {
steps {
sh 'docker compose ps'
}
}
}

post {
success {
echo 'Deployment successful!'
}

failure {
echo 'Deployment failed!'
}
}
}
