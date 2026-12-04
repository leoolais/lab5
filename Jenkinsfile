pipeline {
  agent none
  options {
    skipDefaultCheckout()
    disableConcurrentBuilds()
    timeout(time: 20, unit: 'MINUTES')
  }
  triggers {
    pollSCM('H/2 * * * *')
  }
  stages {
    stage('Intégration continue') {
      agent { label 'built-in' }
      stages {
        stage('Sources Git') {
          steps {
            deleteDir()
            checkout scm
            script {
              env.J5_COMMIT = sh(script: 'git rev-parse HEAD', returnStdout: true).trim()
            }
            echo "Commit Git : ${env.J5_COMMIT}"
          }
        }
        stage('Maven et tests JUnit') {
          steps {
            writeFile file: 'mvn-settings.xml', text: '''<settings>
              <proxies>
                <proxy>
                  <id>http-proxy</id>
                  <active>true</active>
                  <protocol>http</protocol>
                  <host>172.16.128.1</host>
                  <port>8080</port>
                  <nonProxyHosts>localhost|127.0.0.1|sonar</nonProxyHosts>
                </proxy>
                <proxy>
                  <id>https-proxy</id>
                  <active>true</active>
                  <protocol>https</protocol>
                  <host>172.16.128.1</host>
                  <port>8080</port>
                  <nonProxyHosts>localhost|127.0.0.1|sonar</nonProxyHosts>
                </proxy>
              </proxies>
            </settings>'''
            sh 'mvn -B -s mvn-settings.xml clean verify'
          }
          post {
            always {
              junit testResults: 'target/surefire-reports/TEST-*.xml', allowEmptyResults: true
            }
          }
        }
        stage('Analyse SonarQube et Quality Gate') {
          steps {
            withSonarQubeEnv('j5-sonar') {
              sh '''mvn -B -s mvn-settings.xml org.sonarsource.scanner.maven:sonar-maven-plugin:5.1.0.4751:sonar \
                -Dsonar.projectKey=j5-app -Dsonar.scanner.skipJreProvisioning=true \
                -Dsonar.qualitygate.wait=true -Dsonar.qualitygate.timeout=300'''
            }
          }
        }
        stage('Archiver et transférer') {
          steps {
            archiveArtifacts artifacts: 'target/j5-app.jar', fingerprint: true
            stash name: 'livraison', includes: 'target/j5-app.jar,Dockerfile,.dockerignore,k8s/*.yaml,scripts/deploy.ps1'
          }
        }
      }
    }
    stage('Déployer sur K3s et vérifier HTTP') {
      agent { label 'windows-docker' }
      steps {
        deleteDir()
        unstash 'livraison'
        bat 'powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File scripts\\deploy.ps1 -BuildNumber %BUILD_NUMBER% -Commit %J5_COMMIT%'
      }
    }
  }
}
