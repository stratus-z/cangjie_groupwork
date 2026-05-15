package ohos_app_cangjie_entry.models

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
