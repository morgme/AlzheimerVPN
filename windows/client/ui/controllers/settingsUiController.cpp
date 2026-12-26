#include "settingsUiController.h"

#include <QDebug>
#include <QDir>
#include <QCoreApplication>
#include <QPointer>
#include <QThreadPool>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QOperatingSystemVersion>
#include <QFile>
#ifdef Q_OS_WIN
#include <QBuffer>
#include <QFileInfo>
#include <QImageReader>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QElapsedTimer>
#include <QTcpSocket>
#include <QTimer>
#include <algorithm>

namespace {
class DesktopProbe final : public QObject {
public:
    DesktopProbe(QObject *parent, bool tcp, int &value) : QObject(parent), tcp(tcp), result(value) {
        QTimer::singleShot(0, this, [this] { sample(); });
    }
private:
    bool tcp;
    int &result;
    int attempts = 0;
    QList<int> values;
    QElapsedTimer clock;
    QObject *pending = nullptr;
    void finish(QObject *request, int value) {
        if (pending != request) return;
        pending = nullptr;
        request->disconnect(this);
        request->deleteLater();
        if (value > 0) values.append(value);
        int pause = 180;
        if (++attempts == 3) {
            std::sort(values.begin(), values.end());
            result = values.isEmpty() ? value : values.size() == 2
                    ? (values.first() + values.last() + 1) / 2 : values[values.size()/2];
            attempts = 0;
            values.clear();
            pause = 30000;
        }
        QTimer::singleShot(pause, this, [this] { sample(); });
    }
    void sample() {
        clock.start();
        if (tcp) {
            auto *socket = new QTcpSocket(this);
            pending = socket;
            connect(socket, &QTcpSocket::connected, this, [this,socket] {
                finish(socket, qMax(1,int(clock.elapsed())));
            });
            connect(socket, &QTcpSocket::errorOccurred, this, [this,socket] { finish(socket,-1); });
            QTimer::singleShot(4000, socket, [this,socket] { finish(socket,-2); });
            socket->connectToHost(QStringLiteral("www.gstatic.com"),443);
        } else {
            auto *manager = new QNetworkAccessManager(this);
            pending = manager;
            QNetworkRequest request(QUrl(QStringLiteral("https://www.gstatic.com/generate_204")));
            auto *reply = manager->get(request);
            connect(reply, &QNetworkReply::finished, this, [this,reply,manager] {
                const bool ok = reply->error() == QNetworkReply::NoError &&
                    reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt() == 204;
                finish(manager,ok ? qMax(1,int(clock.elapsed())) : -1);
            });
            QTimer::singleShot(4000, manager, [this,manager,reply] {
                reply->disconnect(this);
                finish(manager,-2);
            });
        }
    }
};
}
#endif

#include "core/utils/errorCodes.h"
#include "core/utils/routeModes.h"
#include "core/utils/commonStructs.h"
#include "core/controllers/logsController.h"
#include "systemController.h"
#include "amneziaApplication.h"
#include "version.h"
#ifdef Q_OS_ANDROID
    #include "platforms/android/android_controller.h"
    #include "platforms/android/android_utils.h"
#endif

#if defined(Q_OS_IOS) || defined(MACOS_NE)
    #include "core/utils/swiftBridge.h"
#endif

SettingsUiController::SettingsUiController(SettingsController* settingsController,
                                         ServersController* serversController,
                                         QObject *parent)
    : QObject(parent),
      m_settingsController(settingsController),
      m_serversController(serversController)
{
#ifdef Q_OS_ANDROID
    connect(AndroidController::instance(), &AndroidController::notificationStateChanged, this, &SettingsUiController::onNotificationStateChanged);
    connect(AndroidController::instance(), &AndroidController::activityPaused, this, &SettingsUiController::activityPaused);
    connect(AndroidController::instance(), &AndroidController::activityResumed, this, &SettingsUiController::activityResumed);
#endif

    m_settingsController->checkIfNeedDisableLogs();
    if (m_settingsController->isDevGatewayEnv()) {
        m_settingsController->enableDevMode();
    }
}

void SettingsUiController::requestDashboard()
{
#ifdef Q_OS_ANDROID
    if (m_dashboardBusy) return;
    const auto activity = AndroidUtils::getActivity();
    if (!activity.isValid()) return;
    m_dashboardBusy = true;
    QThreadPool::globalInstance()->start([activity, self = QPointer<SettingsUiController>(this)] {
        const auto json = activity.callObjectMethod("dashboardJson", "()Ljava/lang/String;");
        const auto data = QJsonDocument::fromJson(json.toString().toUtf8()).object().toVariantMap();
        QMetaObject::invokeMethod(QCoreApplication::instance(), [self, data] {
            if (!self) return;
            self->m_dashboardBusy = false;
            if (!data.isEmpty()) emit self->dashboardReady(data);
        }, Qt::QueuedConnection);
    });
#endif
}

QString SettingsUiController::flagDraft() const
{
#ifdef Q_OS_ANDROID
    const auto activity = AndroidUtils::getActivity();
    if (activity.isValid()) return activity.callObjectMethod("flagDraft", "()Ljava/lang/String;").toString();
#endif
    return {};
}

void SettingsUiController::readDesktopFlag(const QUrl &url)
{
#ifdef Q_OS_WIN
    const QString path = url.toLocalFile();
    if (path.isEmpty() || path.startsWith("//") || QFileInfo(path).size() > 32 * 1024 * 1024) {
        emit desktopFlagReady("error");
        return;
    }
    QThreadPool::globalInstance()->start([path, self = QPointer<SettingsUiController>(this)] {
        QString value = QStringLiteral("error");
        QImageReader reader(path);
        reader.setAutoTransform(true);
        const QSize size = reader.size();
        if (size.isValid() && qint64(size.width()) * size.height() <= 60000000 &&
            QList<QByteArray>{"png","jpeg","webp","bmp"}.contains(reader.format())) {
            reader.setScaledSize(size.scaled(128,96,Qt::KeepAspectRatio));
            QImage image = reader.read();
            QBuffer buffer;
            buffer.open(QIODevice::WriteOnly);
            if (!image.isNull() && image.save(&buffer,"PNG"))
                value = QStringLiteral("data:image/png;base64,") + QString::fromLatin1(buffer.data().toBase64());
        }
        QMetaObject::invokeMethod(QCoreApplication::instance(), [self,value] {
            if (self) emit self->desktopFlagReady(value);
        }, Qt::QueuedConnection);
    });
#else
    Q_UNUSED(url)
#endif
}

void SettingsUiController::chooseFlag(const QString &draft)
{
#ifdef Q_OS_ANDROID
    const auto activity = AndroidUtils::getActivity();
    if (activity.isValid()) {
        const auto arg = QJniObject::fromString(draft);
        activity.callMethod<void>("chooseFlag", "(Ljava/lang/String;)V", arg.object<jstring>());
    }
#else
    Q_UNUSED(draft)
#endif
}

QString SettingsUiController::takeFlagResult(bool expire) const
{
#ifdef Q_OS_ANDROID
    const auto activity = AndroidUtils::getActivity();
    if (activity.isValid()) return activity.callObjectMethod("takeFlagResult", "(Z)Ljava/lang/String;", jboolean(expire)).toString();
#else
    Q_UNUSED(expire)
#endif
    return QStringLiteral("error");
}

void SettingsUiController::setLatencyActive(bool enabled, bool tcp)
{
#ifdef Q_OS_ANDROID
    const auto activity = AndroidUtils::getActivity();
    if (activity.isValid()) activity.callMethod<void>("setLatencyActive", "(ZZ)V", jboolean(enabled), jboolean(tcp));
#else
    #ifdef Q_OS_WIN
    delete m_latencyProbe;
    m_latency = 0;
    m_latencyProbe = enabled ? new DesktopProbe(this, tcp, m_latency) : nullptr;
    #else
    Q_UNUSED(enabled)
    Q_UNUSED(tcp)
    #endif
#endif
}

int SettingsUiController::latencyMs() const
{
#ifdef Q_OS_WIN
    return m_latency;
#endif
#ifdef Q_OS_ANDROID
    const auto activity = AndroidUtils::getActivity();
    if (activity.isValid()) return int(activity.callMethod<jlong>("latencyMs", "()J"));
#endif
    return 0;
}

void SettingsUiController::openAndroidVpnSettings()
{
#ifdef Q_OS_ANDROID
    const auto activity = AndroidUtils::getActivity();
    if (activity.isValid()) {
        activity.callMethod<void>("openVpnSettings", "()V");
    }
#endif
}

QStringList SettingsUiController::flagCodes() const
{
    const QDir flags(QStringLiteral(":/countriesFlags/images/flagKit"));
    QStringList codes;
    for (const auto &file : flags.entryList({ QStringLiteral("??.svg") }, QDir::Files, QDir::Name)) {
        codes.append(file.left(2));
    }
    return codes;
}

void SettingsUiController::toggleAmneziaDns(bool enable)
{
    m_settingsController->toggleAmneziaDns(enable);
    emit amneziaDnsToggled(enable);
}

bool SettingsUiController::isAmneziaDnsEnabled()
{
    return m_settingsController->isAmneziaDnsEnabled();
}

QString SettingsUiController::getPrimaryDns()
{
    return m_settingsController->getPrimaryDns();
}

void SettingsUiController::setPrimaryDns(const QString &dns)
{
    m_settingsController->setPrimaryDns(dns);
    emit primaryDnsChanged();
}

QString SettingsUiController::getSecondaryDns()
{
    return m_settingsController->getSecondaryDns();
}

void SettingsUiController::setSecondaryDns(const QString &dns)
{
    m_settingsController->setSecondaryDns(dns);
    emit secondaryDnsChanged();
}

bool SettingsUiController::isLoggingEnabled()
{
    return m_settingsController->isLoggingEnabled();
}

void SettingsUiController::toggleLogging(bool enable)
{
    m_settingsController->toggleLogging(enable);
    if (enable == true) {
        qInfo().noquote() << QString("Logging has enabled on %1 version %2 %3").arg(APPLICATION_NAME, APP_VERSION, GIT_COMMIT_HASH);
        qInfo().noquote() << QString("%1 (%2)").arg(QSysInfo::prettyProductName(), QSysInfo::currentCpuArchitecture());
    }
    emit loggingStateChanged();
}

void SettingsUiController::exportLogsFile(const QString &fileName)
{
    if (!SystemController::saveFile(fileName, LogsController::readAll(LogsController::Stream::App))) {
        qInfo() << "SettingsUiController::exportLogsFile: save or share was cancelled or failed";
    }
}

void SettingsUiController::clearLogs()
{
    m_settingsController->clearLogs();

    qInfo().noquote() << QString("Started %1 version %2 %3").arg(APPLICATION_NAME, APP_VERSION, GIT_COMMIT_HASH);
    qInfo().noquote() << QString("%1 (%2)").arg(QSysInfo::prettyProductName(), QSysInfo::currentCpuArchitecture());
    qInfo().noquote() << QString("SSL backend: %1").arg(QSslSocket::sslLibraryVersionString());
}

void SettingsUiController::backupAppConfig(const QString &fileName)
{
    QByteArray data = m_settingsController->backupAppConfig();
    if (!SystemController::saveFile(fileName, data)) {
        qInfo() << "SettingsUiController::backupAppConfig: save or share was cancelled or failed";
    }
}

void SettingsUiController::restoreAppConfig(const QString &fileName)
{
    QByteArray data;

    if (!SystemController::readFile(fileName, data)) {
        emit errorOccurred(ErrorCode::OpenError);
        return;
    }

    restoreAppConfigFromData(data);
}

void SettingsUiController::restoreAppConfigFromData(const QByteArray &data)
{
    ErrorCode errorCode = m_settingsController->restoreAppConfigFromData(data);
    if (errorCode == ErrorCode::NoError) {
        emit appLanguageChanged();

        bool amneziaDnsEnabled = m_settingsController->isAmneziaDnsEnabled();
        emit amneziaDnsToggled(amneziaDnsEnabled);

        emit restoreBackupFinished();
        emit autoStartChanged();
        emit startMinimizedChanged();

        if (m_settingsController->unsupportedFormatConfigsSkippedCount() > 0) {
            emit errorOccurred(ErrorCode::RestoreBackupUnsupportedConfigsSkipped);
        }
    } else {
        emit errorOccurred(errorCode);
    }
}

QString SettingsUiController::getAppVersion()
{
#ifdef Q_OS_WIN
    return QStringLiteral(ALZ_WINDOWS_VERSION);
#else
    return m_settingsController->getAppVersion();
#endif
}

void SettingsUiController::clearSettings()
{
    m_settingsController->clearSettings();
    emit autoStartChanged();
    emit startMinimizedChanged();
    emit resetLanguageToSystem();

    emit changeSettingsFinished(tr("All settings have been reset to default values"));

#if defined(Q_OS_IOS) || defined(MACOS_NE)
    SWIFT_BRIDGE_NAMESPACE::clearSettings();
#endif
}

bool SettingsUiController::isAutoConnectEnabled()
{
    return m_settingsController->isAutoConnectEnabled();
}

void SettingsUiController::toggleAutoConnect(bool enable)
{
    m_settingsController->toggleAutoConnect(enable);
}

bool SettingsUiController::isAutoStartEnabled()
{
    return m_settingsController->isAutoStartEnabled();
}

void SettingsUiController::toggleAutoStart(bool enable)
{
    m_settingsController->toggleAutoStart(enable);
    emit autoStartChanged();
    emit startMinimizedChanged();
}

bool SettingsUiController::isStartMinimizedEnabled()
{
    return m_settingsController->isStartMinimizedEnabled();
}

void SettingsUiController::toggleStartMinimized(bool enable)
{
    m_settingsController->toggleStartMinimized(enable);
    emit startMinimizedChanged();
}

bool SettingsUiController::isScreenshotsEnabled()
{
    return m_settingsController->isScreenshotsEnabled();
}

void SettingsUiController::toggleScreenshotsEnabled(bool enable)
{
    m_settingsController->toggleScreenshotsEnabled(enable);
}

bool SettingsUiController::isNewsNotificationsEnabled()
{
    return m_settingsController->isNewsNotificationsEnabled();
}

void SettingsUiController::toggleNewsNotificationsEnabled(bool enable)
{
    m_settingsController->toggleNewsNotificationsEnabled(enable);
}

bool SettingsUiController::isAutoUpdateCheckEnabled()
{
    return m_settingsController->isAutoUpdateCheckEnabled();
}

void SettingsUiController::toggleAutoUpdateCheckEnabled(bool enable)
{
    m_settingsController->toggleAutoUpdateCheckEnabled(enable);
}

bool SettingsUiController::isCameraPresent()
{
#if defined Q_OS_IOS
    return true;
#elif defined Q_OS_ANDROID
    return AndroidController::instance()->isCameraPresent();
#else
    return false;
#endif
}

bool SettingsUiController::isKillSwitchEnabled()
{
    return m_settingsController->isKillSwitchEnabled();
}

void SettingsUiController::toggleKillSwitch(bool enable)
{
    m_settingsController->toggleKillSwitch(enable);
    emit killSwitchEnabledChanged();
    if (enable == false) {
        emit strictKillSwitchEnabledChanged(false);
    } else {
        emit strictKillSwitchEnabledChanged(isStrictKillSwitchEnabled());
    }
}

bool SettingsUiController::isStrictKillSwitchEnabled()
{
    return m_settingsController->isStrictKillSwitchEnabled();
}

void SettingsUiController::toggleStrictKillSwitch(bool enable)
{
    m_settingsController->toggleStrictKillSwitch(enable);
    emit strictKillSwitchEnabledChanged(enable);
}

bool SettingsUiController::isNotificationPermissionGranted()
{
#ifdef Q_OS_ANDROID
    return AndroidController::instance()->isNotificationPermissionGranted();
#else
    return true;
#endif
}

void SettingsUiController::requestNotificationPermission()
{
#ifdef Q_OS_ANDROID
    AndroidController::instance()->requestNotificationPermission();
#endif
}

QString SettingsUiController::getInstallationUuid()
{
    return m_settingsController->getInstallationUuid();
}

void SettingsUiController::enableDevMode()
{
    m_settingsController->enableDevMode();
    emit devModeEnabled();
}

bool SettingsUiController::isDevModeEnabled()
{
    return m_settingsController->isDevModeEnabled();
}

QString SettingsUiController::getDevGatewayEndpoint()
{
    return m_settingsController->devGatewayEndpoint();
}

QString SettingsUiController::getDevGatewayProxyStorages()
{
    return m_settingsController->devGatewayProxyStorages();
}

QString SettingsUiController::getDevGatewayPublicKey()
{
    return m_settingsController->devGatewayPublicKey();
}

void SettingsUiController::saveDevGatewayConfig(const QString &endpoint, const QString &proxyStorages,
                                                const QString &publicKey)
{
    m_settingsController->setDevGatewayConfig(endpoint, proxyStorages, publicKey);
    emit devGatewayConfigChanged();
}

bool SettingsUiController::isDevGatewayEnv()
{
    return m_settingsController->isDevGatewayEnv();
}

void SettingsUiController::toggleDevGatewayEnv(bool enabled)
{
    m_settingsController->toggleDevGatewayEnv(enabled);
    emit devGatewayEnvChanged(enabled);
}

bool SettingsUiController::isOnTv()
{
#ifdef Q_OS_ANDROID
    return AndroidController::instance()->isOnTv();
#else
    return false;
#endif
}

bool SettingsUiController::isHomeAdLabelVisible()
{
    return m_settingsController->isHomeAdLabelVisible();
}

void SettingsUiController::disableHomeAdLabel()
{
    m_settingsController->disableHomeAdLabel();
    emit isHomeAdLabelVisibleChanged(false);
}
