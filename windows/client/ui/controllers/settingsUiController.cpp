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
#include "flagLimits.h"
#include "sessionPolicy.h"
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
    int values[LatencyPolicy::sampleCount] = {};
    QElapsedTimer clock;
    QElapsedTimer series;
    QNetworkAccessManager manager;
    QObject *pending = nullptr;

    int elapsedMs() const {
        return qMax(1, int((clock.nsecsElapsed() + 500000) / 1000000));
    }

    void finish(QObject *request, int value) {
        if (pending != request) return;
        pending = nullptr;
        request->disconnect(this);
        request->deleteLater();
        if (series.elapsed() >= LatencyPolicy::budgetMs) value = -2;
        if (value > 0) {
            if (attempts >= 0) values[attempts] = value;
            if (++attempts < LatencyPolicy::sampleCount) {
                QTimer::singleShot(0, this, [this] { sample(); });
                return;
            }
            value = LatencyPolicy::median(values[0], values[1], values[2]);
        }
        result = value;
        attempts = 0;
        series.invalidate();
        QTimer::singleShot(LatencyPolicy::intervalMs(value), this, [this] { sample(); });
    }

    void sample() {
        if (!series.isValid()) {
            attempts = tcp ? 0 : -LatencyPolicy::warmups;
            series.start();
        }
        const int timeout = qBound(1, LatencyPolicy::budgetMs - int(series.elapsed()), LatencyPolicy::timeoutMs);
        clock.start();
        if (tcp) {
            auto *socket = new QTcpSocket(this);
            pending = socket;
            connect(socket, &QTcpSocket::hostFound, this, [this] { clock.restart(); });
            connect(socket, &QTcpSocket::connected, this, [this, socket] { finish(socket, elapsedMs()); });
            connect(socket, &QTcpSocket::errorOccurred, this, [this, socket] { finish(socket, -1); });
            QTimer::singleShot(timeout, socket, [this, socket] { finish(socket, -2); });
            socket->connectToHost(QStringLiteral("www.gstatic.com"), 443);
        } else {
            QNetworkRequest request(QUrl(QStringLiteral("https://www.gstatic.com/generate_204")));
            request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);
            request.setAttribute(QNetworkRequest::CookieLoadControlAttribute, QNetworkRequest::Manual);
            request.setAttribute(QNetworkRequest::CookieSaveControlAttribute, QNetworkRequest::Manual);
            auto *reply = manager.head(request);
            pending = reply;
            connect(reply, &QNetworkReply::requestSent, this, [this] { clock.restart(); });
            connect(reply, &QNetworkReply::finished, this, [this, reply] {
                const bool ok = reply->error() == QNetworkReply::NoError &&
                    reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt() == 204;
                finish(reply, ok ? elapsedMs() : -1);
            });
            QTimer::singleShot(timeout, reply, [this, reply] {
                if (pending != reply) return;
                finish(reply, -2);
                reply->abort();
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
    const QString path = QDir::fromNativeSeparators(url.toLocalFile());
    if (!url.isLocalFile() || !url.authority().isEmpty() || path.size() < 4
        || !path[0].isLetter() || path.mid(1, 2) != ":/" || path.indexOf(':', 2) >= 0) {
        emit desktopFlagReady("error");
        return;
    }
    QThreadPool::globalInstance()->start([path, self = QPointer<SettingsUiController>(this)] {
        const QString value = [&path]() -> QString {
            const QString error = QStringLiteral("error");
            const QFileInfo info(path);
            if (!info.isFile() || info.isSymLink() || info.size() > FlagLimits::maxBytes)
                return error;
            QFile file(path);
            if (!file.open(QIODevice::ReadOnly))
                return error;
            QByteArray data = file.read(FlagLimits::maxBytes + 1);
            if (file.error() != QFileDevice::NoError || !file.atEnd() || data.isEmpty()
                || data.size() > FlagLimits::maxBytes)
                return error;

            // Select a decoder before asking Qt for dimensions.
            QByteArray format;
            if (data.startsWith("\x89PNG\r\n\x1a\n")) format = "png";
            else if (data.startsWith("\xff\xd8\xff")) format = "jpeg";
            else if (data.startsWith("BM")) format = "bmp";
            else if (data.startsWith("RIFF") && data.mid(8, 4) == "WEBP") format = "webp";
            else return error;

            QBuffer input(&data);
            if (!input.open(QIODevice::ReadOnly)) return error;
            QImageReader reader(&input, format);
            reader.setAutoDetectImageFormat(false);
            reader.setAutoTransform(true);
            const QSize size = reader.size();
            if (!FlagLimits::accepts(data.size(), size.width(), size.height()))
                return error;
            reader.setScaledSize(size.scaled(128, 96, Qt::KeepAspectRatio).expandedTo(QSize(1, 1)));
            QImage image = reader.read();
            if (image.isNull()) return error;
            if (image.width() > 128 || image.height() > 96)
                image = image.scaled(128, 96, Qt::KeepAspectRatio, Qt::SmoothTransformation);
            QBuffer buffer;
            if (!buffer.open(QIODevice::WriteOnly) || !image.save(&buffer, "PNG"))
                return error;
            return QStringLiteral("data:image/png;base64,") + QString::fromLatin1(buffer.data().toBase64());
        }();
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

QVariantMap SettingsUiController::desktopUsageTick(bool connected, qint64 start, qint64 last) const
{
#ifdef Q_OS_WIN
    using SessionPolicy::Action;
    QElapsedTimer timer;
    timer.start();
    const qint64 now = timer.msecsSinceReference();
    const auto action = SessionPolicy::decide(connected, start, last, now);
    const bool count = action == Action::kACCUMULATE || action == Action::kFINALIZE;
    return { { "now", now }, { "start", action == Action::kBEGIN_SESSION },
             { "save", action != Action::kIGNORE }, { "delta", count ? now - last : 0 } };
#else
    Q_UNUSED(connected)
    Q_UNUSED(start)
    Q_UNUSED(last)
    return {};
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
