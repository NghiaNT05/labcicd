pipeline {
  agent any

  parameters {
    string(name: 'DEPLOY_HOST', defaultValue: '', description: 'VM2 IP/host to deploy to (e.g. its private IP)')
    string(name: 'DEPLOY_USER', defaultValue: 'ubuntu', description: 'SSH user on VM2')
    string(name: 'APP_PORT', defaultValue: '8000', description: 'App port on VM2')
  }

  environment {
    APP_DIR     = '/opt/labcicd-app'
    APP_VERSION = "build-${env.BUILD_NUMBER}"
    SSH_OPTS    = '-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null'
  }

  stages {
    stage('Checkout') {
      steps {
        checkout scm
      }
    }

    stage('Test') {
      steps {
        dir('demo-app') {
          sh 'python3 -m unittest -v'
        }
      }
    }

    stage('Deploy') {
      steps {
        sshagent(credentials: ['vm2-deploy-key']) {
          sh '''
            set -eu
            test -n "$DEPLOY_HOST" || { echo "DEPLOY_HOST parameter is required"; exit 1; }
            scp $SSH_OPTS demo-app/app.py "$DEPLOY_USER@$DEPLOY_HOST:$APP_DIR/app.py"
            ssh $SSH_OPTS "$DEPLOY_USER@$DEPLOY_HOST" \
              "echo APP_VERSION=$APP_VERSION | sudo tee $APP_DIR/app.env >/dev/null && sudo systemctl restart labcicd-app"
          '''
        }
      }
    }

    stage('Smoke test') {
      steps {
        sh '''
          set -eu
          for i in $(seq 1 10); do
            if curl -fsS "http://$DEPLOY_HOST:$APP_PORT/health" | grep -q ok; then
              echo "Smoke test passed"
              exit 0
            fi
            sleep 2
          done
          echo "Smoke test failed"
          exit 1
        '''
      }
    }
  }

  post {
    success {
      echo "Deployed ${APP_VERSION} to ${params.DEPLOY_HOST}:${params.APP_PORT}"
    }
    failure {
      echo "Pipeline failed — check the stage logs above."
    }
  }
}
