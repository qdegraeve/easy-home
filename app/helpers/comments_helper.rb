# Where the comments of a record are shown (ADR 0026): the sheet of a task, the Historique tab of a plant or an
# equipment.
module CommentsHelper
  def comments_home_path(record)
    record.is_a?(Task) ? task_path(record) : polymorphic_path(record, tab: "history")
  end

  # The comments of a record, where they are written: those of a plant or an equipment, or those written from a task.
  def comments_url_for(record)
    case record
    when Plant then plant_comments_path(record)
    when Equipment then equipment_comments_path(record)
    when Task then task_comments_path(record)
    end
  end
end
