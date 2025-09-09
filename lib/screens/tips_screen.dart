import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:safewalk/screens/chat_screen.dart';
import '../providers/tips_provider.dart';
import '../models/tip_model.dart';

class TipsScreen extends StatelessWidget {
  const TipsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tipsProvider = Provider.of<TipsProvider>(context);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            icon: CircleAvatar(
              backgroundImage: AssetImage('pictures/chatbot.png'),
              radius: 16,
              backgroundColor: Colors.transparent,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ChatScreen()),
              );
            },
          ),
        ],
        title: Text("Safety Tips"),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // 🔍 Search bar
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              onChanged: tipsProvider.setSearchQuery,
              decoration: InputDecoration(
                hintText: "Search tips...",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          // 📂 Category dropdown
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: DropdownButton<String>(
              value: tipsProvider.selectedCategory,
              isExpanded: true,
              items: kTipCategories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) tipsProvider.setCategory(value);
              },
            ),
          ),

          SizedBox(height: 8),

          // 📋 List of tips
          Expanded(
            child: tipsProvider.isLoading
                ? Center(child: CircularProgressIndicator())
                : tipsProvider.filteredTips.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text(
                          "No tips found",
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                        if (tipsProvider.error != null) ...[
                          SizedBox(height: 8),
                          Text(
                            "Error: ${tipsProvider.error}",
                            style: TextStyle(fontSize: 14, color: Colors.red),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => tipsProvider.initializeTips(),
                          child: Text("Retry"),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: tipsProvider.filteredTips.length,
                    itemBuilder: (context, index) {
                      Tip tip = tipsProvider.filteredTips[index];
                      return Card(
                        margin: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: Icon(
                            Icons.lightbulb_outline,
                            color: Colors.deepPurple,
                          ),
                          title: Text(tip.title),
                          subtitle: Text(
                            tip.description.length > 50
                                ? "${tip.description.substring(0, 50)}..."
                                : tip.description,
                          ),
                          trailing: IconButton(
                            icon: Icon(
                              tip.isFavorite ? Icons.star : Icons.star_border,
                              color: tip.isFavorite
                                  ? Colors.amber
                                  : Colors.grey,
                            ),
                            onPressed: () {
                              tipsProvider.toggleFavorite(tip.id);
                            },
                          ),
                          // 👇 Tap opens full detail dialog
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text(tip.title),
                                content: Text(tip.description),
                                actions: [
                                  TextButton(
                                    child: Text("Close"),
                                    onPressed: () => Navigator.of(ctx).pop(),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
