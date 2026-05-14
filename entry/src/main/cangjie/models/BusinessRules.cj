package ohos_app_cangjie_entry.models

import std.collection.ArrayList

public class TaskMetrics {
    public let pendingApplications: Int64
    public let approvedApplications: Int64
    public let expectedCost: Int64

    public init(pendingApplications: Int64, approvedApplications: Int64, expectedCost: Int64) {
        this.pendingApplications = pendingApplications
        this.approvedApplications = approvedApplications
        this.expectedCost = expectedCost
    }
}

public func isPublisher(job: Job, userName: String): Bool {
    return userName.size > 0 && job.publisherName == userName
}

public func findApplication(job: Job, userName: String): Option<Application> {
    if (userName.size == 0) {
        return None
    }
    for (app in job.applications) {
        if (app.name == userName) {
            return Some(app)
        }
    }
    return None
}

public func applicationStatusOf(job: Job, userName: String): String {
    match (findApplication(job, userName)) {
        case Some(app) => return app.status
        case None => return ""
    }
}

public func canApply(job: Job, userName: String): Bool {
    return userName.size > 0 &&
        !isPublisher(job, userName) &&
        findApplication(job, userName).isNone() &&
        job.recruited < job.totalQuota &&
        job.status != TaskStatus.closed &&
        job.status != TaskStatus.completed &&
        job.status != TaskStatus.inProgress
}

public func canCancelApplication(status: String): Bool {
    return status == ApplicationStatus.pending
}

public func hasKeyword(job: Job, keyword: String): Bool {
    let value = keyword.trimAscii()
    if (value.size == 0) {
        return true
    }
    return job.title.indexOf(value).isSome() ||
        job.desc.indexOf(value).isSome() ||
        job.location.indexOf(value).isSome() ||
        job.publisherName.indexOf(value).isSome()
}

public func matchesTaskType(job: Job, selectedType: String): Bool {
    return selectedType == TaskType.all || job.taskType == selectedType
}

public func countApplications(job: Job, status: String): Int64 {
    var count: Int64 = 0
    for (app in job.applications) {
        if (app.status == status) {
            count++
        }
    }
    return count
}

public func taskMetrics(job: Job): TaskMetrics {
    let pending = countApplications(job, ApplicationStatus.pending)
    let approved = countApplications(job, ApplicationStatus.approved)
    return TaskMetrics(pending, approved, approved * job.salary)
}

public func statusForJob(job: Job): String {
    if (job.status == TaskStatus.closed || job.status == TaskStatus.completed) {
        return job.status
    }
    if (job.recruited >= job.totalQuota) {
        return TaskStatus.inProgress
    }
    if (countApplications(job, ApplicationStatus.pending) > 0) {
        return TaskStatus.reviewing
    }
    return TaskStatus.recruiting
}

public func calculateIncomeSummary(jobs: ArrayList<Job>, userName: String): IncomeSummary {
    let records = ArrayList<IncomeRecord>()
    var totalEarned = 0
    var monthEarned = 0
    var earnedCount = 0

    for (job in jobs) {
        match (findApplication(job, userName)) {
            case Some(app) =>
                if (app.status == ApplicationStatus.approved || app.status == ApplicationStatus.inProgress || app.status == ApplicationStatus.completed) {
                    totalEarned += job.salary
                    monthEarned += job.salary
                    earnedCount++
                    records.add(IncomeRecord(job.title, job.salary, "已到账", job.workingTime))
                }
            case None => ()
        }
    }

    return IncomeSummary(totalEarned, monthEarned, earnedCount, records)
}
