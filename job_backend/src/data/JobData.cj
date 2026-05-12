package job_backend.data

import job_backend.models.*
import std.collection.*

public let users = HashMap<String, User>()
public let tokens = HashMap<String, String>()
public let jobs = ArrayList<Job>()
public var nextJobId: Int64 = 1

public func findJob(jobId: Int64): Option<Job> {
    for (job in jobs) {
        if (job.id == jobId) {
            return Some(job)
        }
    }
    return None
}

public func removeJob(jobId: Int64): Bool {
    for (index in 0 .. jobs.size) {
        if(jobs[index].id == jobId) {
            jobs.remove(index .. index + 1)
            return true
        }
    }
    return false
}
