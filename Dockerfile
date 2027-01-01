# Build from repository root; SERVICE must be one of the three application modules.
FROM maven:3.10.2-eclipse-temurin-27 AS build
ARG SERVICE
WORKDIR /build
COPY applications/ ./applications/
RUN case "$SERVICE" in trade-service|risk-service|reporting-service) ;; *) exit 1 ;; esac \
    && mvn -B -ntp -f applications/pom.xml -pl "$SERVICE" -am package -DskipTests \
    && cp "applications/$SERVICE/target/$SERVICE.jar" /build/app.jar
FROM eclipse-temurin:21-jre-alpine
# Refresh vendor-supported Alpine security patches before dropping root.
RUN apk upgrade --no-cache
WORKDIR /app
COPY --from=build --chown=10001:10001 /build/app.jar /app/app.jar
USER 10001:10001
EXPOSE 8080
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=65.0 -Djava.io.tmpdir=/tmp"
ENTRYPOINT ["java","-jar","/app/app.jar"]
