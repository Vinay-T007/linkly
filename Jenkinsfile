// Reading only: the Jenkins equivalent of .github/workflows/ci.yml
pipeline {
  agent any
  environment { POSTGRES_PASSWORD = 'ci-only-password' }
  stages {
    stage('Build and start') { steps { sh 'docker compose up -d --build --wait' } }
    stage('Smoke test')      { steps { sh './scripts/smoke.sh' } }
    stage('Scan') {
      steps { sh 'trivy image --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 linkly:local' }
    }
  }
  post { always { sh 'docker compose down -v' } }
}
