---
title: 'How i tried to implement horizontal snapping list in React Native?'
description: 'To understand why I need to implement it — there is an example how what a simple horizontal FlatList looks like:'
pubDate: 'Apr 27 2022'
series: 'Horizontal snapping list in React Native'
seriesPart: 1
tags: ['react-native']
heroImage: '../../assets/blog/snapping-list-part-1.gif'
---

To understand why I need to implement it — there is an example how what a simple horizontal FlatList looks like:

![just flatlist](../../assets/blog/how-i-tried-to-implement-horizontal-snapping-list-in-react-native/just-flatlist.gif)

In this flatlist only 5 items, each item has a name and id, borders, and width equal to the screen width, but instead of text items can contain images or some articles.

Here is the code for this flatlist:

```jsx
import React from 'react';
import {
  Dimensions,
  FlatList,
  SafeAreaView,
  StyleSheet,
  Text,
  View,
} from 'react-native';

const data = [
  {id:1, name: 'Some important info 1'},
  {id:2, name: 'Some important info 2'},
  {id:3, name: 'Some important info 3'},
  {id:4, name: 'Some important info 4'},
  {id:5, name: 'Some important info 5'}
]


const renderItem = ({item}) => {
  return (
      <View style={styles.container}>
        <Text style={styles.title}>{item.name}</Text>
      </View>
  );
};

export const App = () => {
  return (
    <SafeAreaView>
      <FlatList
        data={data}
        renderItem={renderItem}
        horizontal
        showsHorizontalScrollIndicator={false}
      />
    </SafeAreaView>
  );
};

const styles = StyleSheet.create({
  container: {
    height: Dimensions.get('window').height,
    width: Dimensions.get('window').width,
    borderColor: '#000',
    borderWidth: 2,
    justifyContent: 'center',
    alignItems: 'center',
    alignSelf: "center"
  },
  title: {
    fontSize: 20,
  },
});
```

## How make it snap to center every item?

To make it clear I should say, that it’s just React Native props. Just a common props, nothing special, we should add snapToInterval snapToAlignment and decelerationRate props, how it should look in code:

```jsx
<FlatList
  data={data}
  renderItem={renderItem}
  horizontal
  snapToAlignment={'center'}
  decelerationRate={'fast'}
  snapToInterval={Dimensions.get('window').width}
  showsHorizontalScrollIndicator={false}
/>
```

Why snapToInterval is needed here?  
As long, as snapToAlignment the prop is IOS only, but the application should support both platforms, and that’s the reason why snapToInterval is necessary for code.

And there is an example of how it looks in application:

![snapping FlatList](../../assets/blog/how-i-tried-to-implement-horizontal-snapping-list-in-react-native/snapping-flatlist.gif)

## Conclusion

That’s my first article, and I tried to make it understandable and useful for everyone, I hope this article will be useful for someone, who faced the same problem.

---

*Originally published on [Medium](https://medium.com/@poortable/how-i-tried-to-implement-horizontal-snapping-list-in-react-native-f955c1238c9f).*
