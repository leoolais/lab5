FROM eclipse-temurin:21-jre
ARG GIT_COMMIT
ENV J5_GIT_COMMIT=${GIT_COMMIT}
WORKDIR /app
COPY target/j5-app.jar app.jar
USER 10001
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
