package app.easyhome.android

import android.content.Context
import dev.hotwire.navigation.navigator.NavigatorConfiguration
import dev.hotwire.navigation.tabs.HotwireBottomTab

// The sections of the app (UX review v3, "Organisation en trois onglets", then the shopping list between Agenda and
// Maison): one native tab each, with its own navigation stack. Their start pages are Rails routes: / (Tâches:
// Aujourd'hui, then Historique), /agenda, /courses, /house.
fun mainTabs(context: Context) = listOf(
    tab(context, R.string.tab_tasks, R.drawable.ic_tab_tasks, "tasks", R.id.tasks_navigator_host, ""),
    tab(context, R.string.tab_agenda, R.drawable.ic_tab_agenda, "agenda", R.id.agenda_navigator_host, "agenda"),
    tab(
        context, R.string.tab_shopping, R.drawable.ic_tab_shopping, "shopping", R.id.shopping_navigator_host,
        "courses"
    ),
    tab(context, R.string.tab_house, R.drawable.ic_tab_house, "house", R.id.house_navigator_host, "house")
)

private fun tab(context: Context, title: Int, icon: Int, name: String, hostId: Int, path: String) = HotwireBottomTab(
    title = context.getString(title),
    iconResId = icon,
    configuration = NavigatorConfiguration(
        name = name,
        startLocation = BuildConfig.BASE_URL.trimEnd('/') + "/" + path,
        navigatorHostId = hostId
    )
)
