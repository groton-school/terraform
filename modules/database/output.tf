output "required_apis" {
  value = concat(
    ["firestore.googleapis.com"],
    var.database_id == "(default)" ? ["appengine.googleapis.com"] : []
  )
}

output "database_id" {
  value = google_firestore_database.db.name
}

output "region" {
  value = google_firestore_database.db.location_id
}

