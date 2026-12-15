from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ("api", "0001_initial"),
    ]

    operations = [
        migrations.AddField(
            model_name="stock",
            name="owner_role",
            field=models.CharField(default="client", max_length=10),
        ),
    ]
