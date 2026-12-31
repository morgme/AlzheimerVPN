#pragma once

#include <QDateTime>
#include <QJsonObject>
#include <QMutex>
#include <QQueue>
#include <QHash>
#include <chrono>

namespace ApiTraffic {
inline qint64 nowMs()
{
    using namespace std::chrono;
    return duration_cast<milliseconds>(steady_clock::now().time_since_epoch()).count();
}

inline qint64 retryMs(const QJsonObject &body, const QDateTime &now = QDateTime::currentDateTimeUtc())
{
    const auto headers = body.value("headers").toObject();
    for (const auto &field : { body.value("retry_after"), body.value("Retry-After"), body.value("retryAfter"),
                               headers.value("Retry-After"), headers.value("retry-after") }) {
        const QString value = field.toVariant().toString().trimmed();
        if (value.isEmpty()) continue;
        bool valid = false;
        const qint64 seconds = value.toLongLong(&valid);
        if (valid && seconds >= 0 && seconds <= 315360000)
            return qMax<qint64>(1000, seconds * 1000);
        const auto date = QDateTime::fromString(value.endsWith(" GMT", Qt::CaseInsensitive)
                                                    ? value.chopped(4) + " +0000" : value, Qt::RFC2822Date);
        if (date.isValid() && date > now) return qMax<qint64>(1000, now.msecsTo(date));
    }
    return 60000;
}

class Budget {
    struct Window {
        QQueue<qint64> requests;
        qint64 blockedUntil = 0;
    };
    QMutex lock;
    QHash<QString, Window> windows;

public:
    bool acquire(const QString &gateway, qint64 now = nowMs())
    {
        QMutexLocker guard(&lock);
        auto &window = windows[gateway];
        auto &queue = window.requests;
        if (window.blockedUntil > now) return false;
        while (!queue.isEmpty() && queue.head() <= now - 60000) queue.dequeue();
        if (queue.size() >= 20 || (queue.size() >= 6 && queue.at(queue.size() - 6) > now - 10000))
            return false;
        queue.enqueue(now);
        return true;
    }

    void pause(const QString &gateway, qint64 duration, qint64 now = nowMs())
    {
        QMutexLocker guard(&lock);
        auto &window = windows[gateway];
        window.blockedUntil = qMax(window.blockedUntil, now + duration);
    }
};

class AccountCache {
    QString id;
    QJsonObject config;
    QJsonObject data;
    qint64 expiry = 0;

public:
    bool lookup(const QString &server, const QJsonObject &profile, QJsonObject &out, qint64 now = nowMs()) const
    {
        if (now >= expiry || server != id || profile != config || data.isEmpty()) return false;
        out = data;
        return true;
    }

    void store(const QString &server, const QJsonObject &profile, const QJsonObject &account, qint64 now = nowMs())
    {
        id = server;
        config = profile;
        data = account;
        expiry = now + 60000;
    }
};
}
