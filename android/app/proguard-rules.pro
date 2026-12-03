# home_widget -> WorkManager -> Room 이 WorkDatabase_Impl 을 리플렉션으로 만든다. 지우면 릴리스가 켜자마자 죽음.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
