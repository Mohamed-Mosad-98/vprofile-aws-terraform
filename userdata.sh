#!/bin/bash
set -euxo pipefail

exec > >(tee /var/log/vprofile-userdata.log | logger -t user-data -s 2>/dev/console) 2>&1
export DEBIAN_FRONTEND=noninteractive

APP_DIR="/opt/vprofile"
TOMCAT_HOME="/opt/tomcat"
TOMCAT_VERSION="9.0.75"

apt-get update -y
apt-get install -y openjdk-11-jdk git maven wget curl dnsutils netcat-openbsd mysql-client ca-certificates

useradd --system --home "${TOMCAT_HOME}" --shell /usr/sbin/nologin tomcat || true
wget -q "https://archive.apache.org/dist/tomcat/tomcat-9/v${TOMCAT_VERSION}/bin/apache-tomcat-${TOMCAT_VERSION}.tar.gz" -O /tmp/tomcat.tar.gz
mkdir -p "${TOMCAT_HOME}"
tar -xzf /tmp/tomcat.tar.gz --strip-components=1 -C "${TOMCAT_HOME}"
chown -R tomcat:tomcat "${TOMCAT_HOME}"
chmod +x "${TOMCAT_HOME}"/bin/*.sh

cat > /etc/systemd/system/tomcat.service <<'EOF'
[Unit]
Description=Apache Tomcat
After=network.target

[Service]
Type=forking
User=tomcat
Group=tomcat
Environment="JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64"
Environment="CATALINA_HOME=/opt/tomcat"
Environment="CATALINA_BASE=/opt/tomcat"
Environment="CATALINA_PID=/opt/tomcat/temp/tomcat.pid"
Environment="CATALINA_OPTS=-Xms128M -Xmx512M -server"
ExecStart=/opt/tomcat/bin/startup.sh
ExecStop=/opt/tomcat/bin/shutdown.sh
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable tomcat

rm -rf "${APP_DIR}"
git clone --branch Master --single-branch https://github.com/abdelrahmanonline4/sourcecodeseniorwr.git "${APP_DIR}"
cd "${APP_DIR}"

PROPERTIES="src/main/resources/application.properties"
PRODUCER="src/main/java/com/visualpathit/account/service/ProducerServiceImpl.java"
RABBIT_XML="src/main/webapp/WEB-INF/appconfig-rabbitmq.xml"

# التعديلات النهائية
sed -i 's|jdbc:mysql://db01:3306|jdbc:mysql://db01.vprofile.internal:3306|g' "${PROPERTIES}"
sed -i 's|memcached.active.host=mc01|memcached.active.host=mc01.vprofile.internal|g' "${PROPERTIES}"
sed -i 's|rabbitmq.address=rmq01|rabbitmq.address=b-09090910-63ae-4dab-abb7-f12a2baa05a2.mq.us-east-1.on.aws|g' "${PROPERTIES}"
sed -i 's|rabbitmq.port=5672|rabbitmq.port=5671|g' "${PROPERTIES}"
sed -i 's|rabbitmq.username=guest|rabbitmq.username=rabbitadmin|g' "${PROPERTIES}"
sed -i 's|rabbitmq.password=guest|rabbitmq.password=GuestPassword123!|g' "${PROPERTIES}"

# تفعيل TLS
sed -i '/factory.setPassword(RabbitMqUtil.getRabbitMqPassword());/a\
            try {\
                factory.useSslProtocol("TLSv1.2");\
            } catch (Exception e) {\
                throw new RuntimeException("Failed to enable RabbitMQ TLS", e);\
            }' "${PRODUCER}"

sed -i 's|password="${rabbitmq.password}"/>|password="${rabbitmq.password}" use-ssl="true"/>|g' "${RABBIT_XML}"

# البناء والنشر
until nc -z db01.vprofile.internal 3306; do sleep 10; done
mysql --host=db01.vprofile.internal --port=3306 --user=root --password='vprodbpass' accounts < src/main/resources/db_backup.sql

mvn clean install -DskipTests
systemctl stop tomcat || true
rm -rf "${TOMCAT_HOME}/webapps/ROOT"
rm -f "${TOMCAT_HOME}/webapps/ROOT.war"
cp target/*.war "${TOMCAT_HOME}/webapps/ROOT.war"
chown tomcat:tomcat "${TOMCAT_HOME}/webapps/ROOT.war"
systemctl start tomcat